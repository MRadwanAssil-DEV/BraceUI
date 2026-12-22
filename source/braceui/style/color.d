module braceui.style.color;

import std.conv : to;

public struct Color {
    public ubyte red = 255;
    public ubyte green = 255;
    public ubyte blue = 255;
    public ubyte alpha = 0;

    public static @safe pure Color fromHex(string hex) {
        string cleaned = hex;
        if (cleaned.length > 0 && cleaned[0] == '#') {
            cleaned = cleaned[1 .. $];
        }

        if (cleaned.length == 6) {
            ubyte r = cleaned[0 .. 2].to!ubyte(16);
            ubyte g = cleaned[2 .. 4].to!ubyte(16);
            ubyte b = cleaned[4 .. 6].to!ubyte(16);
            return Color(r, g, b, 255);
        }

        if (cleaned.length == 8) {
            ubyte r = cleaned[0 .. 2].to!ubyte(16);
            ubyte g = cleaned[2 .. 4].to!ubyte(16);
            ubyte b = cleaned[4 .. 6].to!ubyte(16);
            ubyte a = cleaned[6 .. 8].to!ubyte(16);
            return Color(r, g, b, a);
        }

        return Color.transparent;
    }

    public @safe pure nothrow Color withAlpha(ubyte newAlpha) const {
        return Color(this.red, this.green, this.blue, newAlpha);
    }

    public static immutable Color transparent = Color(0, 0, 0, 0);
    public static immutable Color white = Color(255, 255, 255, 255);
    public static immutable Color black = Color(0, 0, 0, 255);

    public static immutable Color surfaceLight = Color(250, 250, 252, 255);
    public static immutable Color surfaceDark = Color(18, 18, 22, 255);
    public static immutable Color cardLight = Color(255, 255, 255, 255);
    public static immutable Color cardDark = Color(30, 30, 36, 255);
    public static immutable Color elevatedDark = Color(42, 42, 50, 255);

    public static immutable Color borderLight = Color(218, 222, 228, 255);
    public static immutable Color borderDark = Color(56, 58, 68, 255);
    public static immutable Color divider = Color(128, 128, 128, 64);

    public static immutable Color textPrimaryLight = Color(24, 24, 28, 255);
    public static immutable Color textSecondaryLight = Color(100, 106, 115, 255);
    public static immutable Color textPrimaryDark = Color(242, 244, 248, 255);
    public static immutable Color textSecondaryDark = Color(156, 163, 175, 255);
    public static immutable Color disabled = Color(156, 163, 175, 128);

    public static immutable Color gray50 = Color(249, 250, 251, 255);
    public static immutable Color gray100 = Color(243, 244, 246, 255);
    public static immutable Color gray200 = Color(229, 231, 235, 255);
    public static immutable Color gray300 = Color(209, 213, 219, 255);
    public static immutable Color gray400 = Color(156, 163, 175, 255);
    public static immutable Color gray500 = Color(107, 114, 128, 255);
    public static immutable Color gray600 = Color(75, 85, 99, 255);
    public static immutable Color gray700 = Color(55, 65, 81, 255);
    public static immutable Color gray800 = Color(31, 41, 55, 255);
    public static immutable Color gray900 = Color(17, 24, 39, 255);

    public static immutable Color primary = Color(59, 130, 246, 255);
    public static immutable Color primaryHover = Color(37, 99, 235, 255);
    public static immutable Color primaryActive = Color(29, 78, 216, 255);

    public static immutable Color secondary = Color(107, 114, 128, 255);
    public static immutable Color secondaryHover = Color(75, 85, 99, 255);

    public static immutable Color accent = Color(139, 92, 246, 255);
    public static immutable Color accentHover = Color(124, 58, 237, 255);

    public static immutable Color success = Color(34, 197, 94, 255);
    public static immutable Color successBg = Color(220, 252, 231, 255);

    public static immutable Color warning = Color(245, 158, 11, 255);
    public static immutable Color warningBg = Color(254, 243, 199, 255);

    public static immutable Color danger = Color(239, 68, 68, 255);
    public static immutable Color dangerBg = Color(254, 226, 226, 255);

    public static immutable Color info = Color(14, 165, 233, 255);
    public static immutable Color infoBg = Color(224, 242, 254, 255);

    public static immutable Color redColor = Color(239, 68, 68, 255);
    public static immutable Color greenColor = Color(34, 197, 94, 255);
    public static immutable Color blueColor = Color(59, 130, 246, 255);
    public static immutable Color yellow = Color(250, 204, 21, 255);
    public static immutable Color orange = Color(249, 115, 22, 255);
    public static immutable Color purple = Color(168, 85, 247, 255);
    public static immutable Color pink = Color(236, 72, 153, 255);
    public static immutable Color teal = Color(20, 184, 166, 255);
    public static immutable Color cyan = Color(6, 182, 212, 255);
    public static immutable Color indigo = Color(99, 102, 241, 255);
    public static immutable Color amber = Color(245, 158, 11, 255);
    public static immutable Color lime = Color(132, 204, 22, 255);
    public static immutable Color rose = Color(244, 63, 94, 255);
    public static immutable Color slate = Color(100, 116, 139, 255);
    public static immutable Color zinc = Color(113, 113, 122, 255);
    public static immutable Color neutral = Color(115, 115, 115, 255);
    public static immutable Color stone = Color(120, 113, 108, 255);
}