const std = @import("std");
const wayland = @import("wayland");
const wl = wayland.client.wl;
const xdg = wayland.client.xdg;
const log = std.log.scoped(.window);

const Globals = struct {
    display: ?*wl.Display = null,
    registry: ?*wl.Registry = null,
    compositor: ?*wl.Compositor = null,
    shm: ?*wl.Shm = null,
    wm_base: ?*xdg.WmBase = null,
};

var globals = Globals{};

pub const Window = struct {
    width: i32 = 0,
    height: i32 = 0,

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

    // can't init twice
    pub fn init() !void {
        globals.display = try wl.Display.connect(null);
        errdefer {
            globals.display.?.disconnect();
            globals.display = null;
        }
        globals.registry = try globals.display.?.getRegistry();
        globals.registry.?.setListener(*Globals, registryListener, &globals);
        errdefer {
            globals.registry.?.destroy();
            globals.registry = null;
        }
        if ( globals.display.?.roundtrip() != .SUCCESS ) {
            log.err("roundtrip failed", .{});
            return error.WlError;
        }

        if (globals.compositor == null) { return error.NoWlCompositor; }
        if (globals.shm == null) { return error.NoWlShm; }
        const wm_base = globals.wm_base orelse return error.NoXdgWmBase;

        wm_base.setListener(*Globals, wmBaseListener, &globals);
    }

    pub fn deinit() void {
        // Destroy proxies first (they still need the live connection), then
        // disconnect the display last.
        if (globals.registry) |v| v.destroy();
        if (globals.compositor) |v| v.destroy();
        if (globals.wm_base) |v| v.destroy();
        if (globals.shm) |v| v.destroy();
        if (globals.display) |v| v.disconnect();
        inline for ( @typeInfo(Globals).@"struct".field_names ) |field_name| {
            @field(globals, field_name) = null;
        }
    }

    pub fn create(allocator: std.mem.Allocator, options: Options) !*Window {
        const self = try allocator.create(Window);
        self.* = .{
            .width = options.width,
            .height = options.height,
        };
        errdefer allocator.destroy(self);
        errdefer self.destroy();


        const surface = try globals.compositor.?.createSurface();
        self.surface = surface;

        const xdg_surface = try globals.wm_base.?.getXdgSurface(surface);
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
            if (globals.display.?.roundtrip() != .SUCCESS) return error.WaylandRoundtripFailed;
        }

        try createShmBuffer(self, globals.shm.?);

        surface.attach(self.buffer, 0, 0);
        surface.damage(0, 0, options.width, options.height);
        surface.commit();

        if (globals.display.?.flush() != .SUCCESS) return error.WaylandFlushFailed;
        log.info("created window successfully", .{});

        return self;
    }


    pub fn update(self: *Window, delta_time: f32) void {
        _ = delta_time;
        if ( globals.display.?.dispatch() != .SUCCESS ) {
            self.closed = true;
        }
    }

    pub fn destroy(self: *Window) void {
        if (self.buffer) |buffer| buffer.destroy();
        if (self.toplevel) |toplevel| toplevel.destroy();
        if (self.xdg_surface) |xdg_surface| xdg_surface.destroy();
        if (self.surface) |surface| surface.destroy();
        if (self.shm_data) |data| std.posix.munmap(data);
        self.* = .{};
    }
    pub fn getSize(self: Window) struct { i32, i32 } {
        return .{ self.width, self.height };
    }

    pub fn shouldClose(self: Window) bool {
        return self.closed;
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

fn registryListener(registry: *wl.Registry, event: wl.Registry.Event, _globals: *Globals) void {
    switch (event) {
        .global => |global| {
            if (std.mem.orderZ(u8, global.interface, wl.Compositor.interface.name) == .eq) {
                _globals.compositor = registry.bind(global.name, wl.Compositor, 1) catch return;
            } else if (std.mem.orderZ(u8, global.interface, wl.Shm.interface.name) == .eq) {
                _globals.shm = registry.bind(global.name, wl.Shm, 1) catch return;
            } else if (std.mem.orderZ(u8, global.interface, xdg.WmBase.interface.name) == .eq) {
                _globals.wm_base = registry.bind(global.name, xdg.WmBase, 1) catch return;
            }
        },
        .global_remove => {},
    }
}

fn wmBaseListener(wm_base: *xdg.WmBase, event: xdg.WmBase.Event, _: *Globals) void {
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
