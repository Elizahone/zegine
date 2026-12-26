const std = @import("std");
const wayland = @import("wayland");
const wl = wayland.client.wl;
const xdg = wayland.client.xdg;
const log = std.log.scoped(.window);


pub const Window = struct {
    width: i32 = 0,
    height: i32 = 0,

    display: ?*wl.Display = null,
    registry: ?*wl.Registry = null,
    compositor: ?*wl.Compositor = null,
    shm: ?*wl.Shm = null,
    wm_base: ?*xdg.WmBase = null,
    surface: ?*wl.Surface = null,
    xdg_surface: ?*xdg.Surface = null,
    toplevel: ?*xdg.Toplevel = null,
    buffer: ?*wl.Buffer = null,
    shm_data: ?[]align(std.heap.page_size_min) u8 = null,
    configured: bool = false,
    closed: bool = false,

    pub const Options = struct {
        width: i32 = 800,
        height: i32 = 600,
        title: ?[]const u8 = null,
    };

    pub fn init(options: Options) !*Window {
        const self = try std.heap.c_allocator.create(Window);
        self.* = .{
            .width = options.width,
            .height = options.height,
        };
        errdefer std.heap.c_allocator.destroy(self);
        errdefer self.destroyResources();

        const display = try wl.Display.connect(null);
        self.display = display;
        log.info("created wayland connection successfully", .{});

        const registry = try display.getRegistry();
        self.registry = registry;
        registry.setListener(*Window, registryListener, self);

        if (display.roundtrip() != .SUCCESS) return error.WaylandRoundtripFailed;

        const compositor = self.compositor orelse return error.NoWlCompositor;
        const shm = self.shm orelse return error.NoWlShm;
        const wm_base = self.wm_base orelse return error.NoXdgWmBase;

        wm_base.setListener(*Window, wmBaseListener, self);

        const surface = try compositor.createSurface();
        self.surface = surface;

        const xdg_surface = try wm_base.getXdgSurface(surface);
        self.xdg_surface = xdg_surface;
        xdg_surface.setListener(*Window, xdgSurfaceListener, self);

        const toplevel = try xdg_surface.getToplevel();
        self.toplevel = toplevel;
        toplevel.setListener(*Window, toplevelListener, self);
        toplevel.setTitle("zegine");
        toplevel.setAppId("zegine");

        // The initial commit without a buffer asks the compositor for a configure event.
        surface.commit();

        var attempts: usize = 0;
        while (!self.configured) : (attempts += 1) {
            if (attempts >= 10) return error.WindowNotConfigured;
            if (display.roundtrip() != .SUCCESS) return error.WaylandRoundtripFailed;
        }

        try createShmBuffer(self, shm);

        surface.attach(self.buffer, 0, 0);
        surface.damage(0, 0, options.width, options.height);
        surface.commit();

        if (display.flush() != .SUCCESS) return error.WaylandFlushFailed;
        log.info("created window successfully", .{});

        return self;
    }

    pub fn run(self: *Window) !void {
        const display = self.display orelse return error.NotInitialized;
        while (!self.closed) {
            if (display.dispatch() != .SUCCESS) return error.WaylandDispatchFailed;
        }
    }

    pub fn deinit(self: *Window) void {
        self.destroyResources();
        std.heap.c_allocator.destroy(self);
    }

    fn destroyResources(self: *Window) void {
        if (self.buffer) |buffer| buffer.destroy();
        if (self.toplevel) |toplevel| toplevel.destroy();
        if (self.xdg_surface) |xdg_surface| xdg_surface.destroy();
        if (self.surface) |surface| surface.destroy();
        if (self.shm_data) |data| std.posix.munmap(data);
        if (self.wm_base) |wm_base| wm_base.destroy();
        if (self.shm) |shm| shm.destroy();
        if (self.compositor) |compositor| compositor.destroy();
        if (self.registry) |registry| registry.destroy();
        if (self.display) |display| display.disconnect();
        self.* = .{};
    }
};

fn createShmBuffer(self: *Window, shm: *wl.Shm) !void {
    const fd = try std.posix.memfd_create("zegine", 0);
    defer _ = std.c.close(fd);

    const buffer_size = self.width * self.height * 4;
    if (std.c.ftruncate(fd, @intCast(buffer_size)) != 0) return error.FtruncateFailed;

    const data = try std.posix.mmap(
        null,
        @intCast(buffer_size),
        .{ .READ = true, .WRITE = true },
        .{ .TYPE = .SHARED },
        fd,
        0,
    );
    errdefer std.posix.munmap(data);


    const pool = try shm.createPool(fd, @intCast(buffer_size));
    defer pool.destroy();

    const buffer = try pool.createBuffer(0, self.width, self.height, 4 * self.width, .xrgb8888);
    self.buffer = buffer;
    self.shm_data = data;
}

fn registryListener(registry: *wl.Registry, event: wl.Registry.Event, window: *Window) void {
    switch (event) {
        .global => |global| {
            if (std.mem.orderZ(u8, global.interface, wl.Compositor.interface.name) == .eq) {
                window.compositor = registry.bind(global.name, wl.Compositor, 1) catch return;
            } else if (std.mem.orderZ(u8, global.interface, wl.Shm.interface.name) == .eq) {
                window.shm = registry.bind(global.name, wl.Shm, 1) catch return;
            } else if (std.mem.orderZ(u8, global.interface, xdg.WmBase.interface.name) == .eq) {
                window.wm_base = registry.bind(global.name, xdg.WmBase, 1) catch return;
            }
        },
        .global_remove => {},
    }
}

fn wmBaseListener(wm_base: *xdg.WmBase, event: xdg.WmBase.Event, window: *Window) void {
    _ = window;
    switch (event) {
        .ping => |ping| wm_base.pong(ping.serial),
    }
}

fn xdgSurfaceListener(xdg_surface: *xdg.Surface, event: xdg.Surface.Event, window: *Window) void {
    switch (event) {
        .configure => |configure| {
            xdg_surface.ackConfigure(configure.serial);
            window.configured = true;
        },
    }
}

fn toplevelListener(toplevel: *xdg.Toplevel, event: xdg.Toplevel.Event, window: *Window) void {
    _ = toplevel;
    switch (event) {
        .configure => {},
        .close => window.closed = true,
    }
}
