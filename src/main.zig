const std = @import("std");
const dvui = @import("dvui");
const Backend = dvui.backend;
const Options = dvui.Options;
const Rect = dvui.Rect;
const Color = dvui.Color;
const sdl = Backend.c;

comptime {
    std.debug.assert(@hasDecl(Backend, "SDLBackend"));
}

var gpa_instance = std.heap.GeneralPurposeAllocator(.{}){};
const gpa = gpa_instance.allocator();

pub fn main() !void {
    defer if (gpa_instance.deinit() != .ok) @panic("memory leak");

    // UI & Sound initialization
    var backend = try Backend.initWindow(.{
        .allocator = gpa,
        .size = .{ .w = 800.0, .h = 600.0 },
        .min_size = .{ .w = 100.0, .h = 100.0 },
        .vsync = true,
        .title = "r2m hello world",
    });
    _ = sdl.SDL_InitSubSystem(sdl.SDL_INIT_AUDIO);
    defer backend.deinit();

    var win = try dvui.Window.init(@src(), gpa, backend.backend(), .{});
    defer win.deinit();

    // Main loop
    var interrupted = false;
    main_loop: while (true) {
        const nstime = win.beginWait(interrupted);
        try win.begin(nstime);

        const quit = try backend.addAllEvents(&win);
        if (quit) break :main_loop;

        _ = sdl.SDL_SetRenderDrawColor(backend.renderer, 0, 0, 0, 255);
        _ = sdl.SDL_RenderClear(backend.renderer);

        try gui_frame();

        const end_micros = try win.end(.{});

        try backend.setCursor(win.cursorRequested());
        try backend.textInputRect(win.textInputRequested());

        try backend.renderPresent();
        const wait_event_micros = win.waitTime(end_micros, null);
        interrupted = try backend.waitEventTimeout(wait_event_micros);
    }
}

fn gui_frame() !void {
    var scroll = dvui.scrollArea(@src(), .{}, .{ .expand = .both, .color_fill = .{ .name = .fill_window } });
    defer scroll.deinit();

    _ = dvui.Theme.picker(@src(), .{});

    {
        var scale_val: f32 = 1.0;
        var scaler = dvui.scale(@src(), .{ .scale = &scale_val }, .{ .expand = .horizontal });
        defer scaler.deinit();
    }
}
