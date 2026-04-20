const std = @import("std"); pub fn main() !void { var r: std.Io.Reader = undefined; _ = try r.readSlice(&[_]u8{}); }
