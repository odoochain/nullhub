const std = @import("std"); pub fn main() !void { var buf: [100]u8 = undefined; var w = std.Io.Writer.fixed(&buf); _ = w.buffered(); }
