module silicon_ui.renderer.silicon_renderer;

import std.algorithm.comparison : max, min, clamp;
import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp, sqrt;
import std.string : fromStringz, toStringz;
import std.utf : toUTF32, toUTF8;
import std.file : exists;

import silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

public extern (C) nothrow @nogc {
    bool TTF_Init();
    void TTF_Quit();
    TTF_Font* TTF_OpenFont(const(char)* file, float ptsize);
    void TTF_CloseFont(TTF_Font* font);
    void TTF_SetFontStyle(TTF_Font* font, uint style);
    void TTF_SetFontLineSkip(TTF_Font* font, int lineskip);
    int TTF_GetFontLineSkip(const(TTF_Font)* font);
    bool TTF_GetStringSize(TTF_Font* font, const(char)* text, size_t length, int* w, int* h);
    SDL_Surface* TTF_RenderText_Blended(TTF_Font* font, const(char)* text, size_t length, SDL_Color fg);
}

private struct TTF_Font;

private struct UnitPoint {
    float x;
    float y;
}

private float sgnf(const float v) {
    if (v > 0.0f) return 1.0f;
    if (v < 0.0f) return -1.0f;
    return 0.0f;
}

public string defaultTTFFontPath() {
    version (Windows) return "C:/Windows/Fonts/arial.ttf";
    else version (OSX) return "/System/Library/Fonts/Supplemental/Arial.ttf";
    else {
        immutable string[] candidates = [
            "/usr/share/fonts/TTF/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/usr/share/fonts/dejavu/DejaVuSans.ttf",
        ];
        foreach (candidate; candidates) {
            if (exists(candidate)) return candidate;
        }
        return candidates[0];
    }
}

public class SiliconRenderer {
    private CORNER_RADIUS_TYPE cachedCornerType = CORNER_RADIUS_TYPE.SQUIRCLE;
    private float cachedExponent = 2.0f / 2.6f;
    private float cachedAaWidth = 1.0f;
    private int cachedSegs = 24;

    private SDL_FColor solidColor;
    private SDL_FColor edgeOuterColor;
    private float baseAlpha = 0.0f;

    private UnitPoint[][4] unitPoints;

    public struct ClipShape {
        SDL_FPoint[] points;
        SDL_FPoint[] outerPoints;
    }

    private static float cross(SDL_FPoint a, SDL_FPoint b, SDL_FPoint p) {
        return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
    }

    private static SDL_Vertex interpolate(SDL_Vertex a, SDL_Vertex b, float t) {
        return SDL_Vertex(
            SDL_FPoint(
                a.position.x + (b.position.x - a.position.x) * t,
                a.position.y + (b.position.y - a.position.y) * t),
            SDL_FColor(
                a.color.r + (b.color.r - a.color.r) * t,
                a.color.g + (b.color.g - a.color.g) * t,
                a.color.b + (b.color.b - a.color.b) * t,
                a.color.a + (b.color.a - a.color.a) * t),
            SDL_FPoint(
                a.tex_coord.x + (b.tex_coord.x - a.tex_coord.x) * t,
                a.tex_coord.y + (b.tex_coord.y - a.tex_coord.y) * t));
    }

    private static SDL_Vertex[] clipAgainstShape(SDL_Vertex[] polygon, ClipShape shape) {
        foreach (edge; 0 .. shape.points.length) {
            if (polygon.length == 0) break;

            const SDL_FPoint a = shape.points[edge];
            const SDL_FPoint b = shape.points[(edge + 1) % shape.points.length];
            SDL_Vertex[] clipped;
            SDL_Vertex previous = polygon[$ - 1];
            float previousDistance = cross(a, b, previous.position);
            foreach (current; polygon) {
                const float currentDistance = cross(a, b, current.position);
                const bool previousInside = previousDistance >= -0.0001f;
                const bool currentInside = currentDistance >= -0.0001f;
                if (previousInside != currentInside) {
                    const float t = previousDistance / (previousDistance - currentDistance);
                    clipped ~= interpolate(previous, current, t);
                }
                if (currentInside) clipped ~= current;
                previous = current;
                previousDistance = currentDistance;
            }
            polygon = clipped;
        }
        return polygon;
    }

    private static void appendPolygonFan(ref SDL_Vertex[] vertices, ref int[] indices, SDL_Vertex[] polygon) {
        if (polygon.length < 3) return;
        const int start = cast(int)vertices.length;
        vertices ~= polygon;
        foreach (i; 1 .. polygon.length - 1) {
            indices ~= [start, start + cast(int)i, start + cast(int)i + 1];
        }
    }

    private static SDL_FPoint[] offsetClipPoints(SDL_FPoint[] points, float width) {
        SDL_FPoint[] outerPoints;
        if (points.length < 3 || width <= 0.0f) return outerPoints;

        foreach (i; 0 .. points.length) {
            const SDL_FPoint previous = points[(i + points.length - 1) % points.length];
            const SDL_FPoint current = points[i];
            const SDL_FPoint next = points[(i + 1) % points.length];
            const float previousDx = current.x - previous.x;
            const float previousDy = current.y - previous.y;
            const float nextDx = next.x - current.x;
            const float nextDy = next.y - current.y;
            const float previousLength = sqrt(previousDx * previousDx + previousDy * previousDy);
            const float nextLength = sqrt(nextDx * nextDx + nextDy * nextDy);
            if (previousLength <= 0.0001f || nextLength <= 0.0001f) {
                outerPoints ~= SDL_FPoint(current.x, current.y);
                continue;
            }

            const float previousNx = previousDy / previousLength;
            const float previousNy = -previousDx / previousLength;
            const float nextNx = nextDy / nextLength;
            const float nextNy = -nextDx / nextLength;
            const float denominator = max(0.25f, 1.0f + previousNx * nextNx + previousNy * nextNy);
            outerPoints ~= SDL_FPoint(
                current.x + (previousNx + nextNx) * width / denominator,
                current.y + (previousNy + nextNy) * width / denominator);
        }
        return outerPoints;
    }

    private static SDL_Vertex interpolateTriangle(SDL_Vertex a, SDL_Vertex b, SDL_Vertex c, SDL_FPoint point) {
        const float area = cross(a.position, b.position, c.position);
        const float wa = cross(b.position, c.position, point) / area;
        const float wb = cross(c.position, a.position, point) / area;
        const float wc = 1.0f - wa - wb;
        return SDL_Vertex(
            point,
            SDL_FColor(
                a.color.r * wa + b.color.r * wb + c.color.r * wc,
                a.color.g * wa + b.color.g * wb + c.color.g * wc,
                a.color.b * wa + b.color.b * wb + c.color.b * wc,
                a.color.a * wa + b.color.a * wb + c.color.a * wc),
            SDL_FPoint(
                a.tex_coord.x * wa + b.tex_coord.x * wb + c.tex_coord.x * wc,
                a.tex_coord.y * wa + b.tex_coord.y * wb + c.tex_coord.y * wc));
    }

    private static bool clipSegmentToPolygon(SDL_FPoint a, SDL_FPoint b, SDL_FPoint[] polygon, ref float start, ref float end) {
        float orientation = 0.0f;
        foreach (i; 0 .. polygon.length) {
            orientation += polygon[i].x * polygon[(i + 1) % polygon.length].y
                - polygon[(i + 1) % polygon.length].x * polygon[i].y;
        }
        if (orientation == 0.0f) return false;
        const float direction = orientation > 0.0f ? 1.0f : -1.0f;

        foreach (edge; 0 .. polygon.length) {
            const SDL_FPoint p0 = polygon[edge];
            const SDL_FPoint p1 = polygon[(edge + 1) % polygon.length];
            const float d0 = direction * cross(p0, p1, a);
            const float d1 = direction * cross(p0, p1, b);
            if (d0 < -0.0001f && d1 < -0.0001f) return false;
            if (d0 < -0.0001f) start = max(start, d0 / (d0 - d1));
            else if (d1 < -0.0001f) end = min(end, d0 / (d0 - d1));
            if (start >= end) return false;
        }
        return true;
    }

    private static void appendClipAaFringes(ref SDL_Vertex[] vertices, ref int[] indices, SDL_Vertex[] sourceVertices, int[] sourceIndices, ClipShape[] clipShapes, float width) {
        if (width <= 0.0f) return;

        foreach (triangle; 0 .. sourceIndices.length / 3) {
            const SDL_Vertex a = sourceVertices[sourceIndices[triangle * 3]];
            const SDL_Vertex b = sourceVertices[sourceIndices[triangle * 3 + 1]];
            const SDL_Vertex c = sourceVertices[sourceIndices[triangle * 3 + 2]];
            if (abs(cross(a.position, b.position, c.position)) <= 0.000001f) continue;

            SDL_FPoint[3] trianglePoints = [a.position, b.position, c.position];
            foreach (shapeIndex, shape; clipShapes) {
                if (shape.outerPoints.length != shape.points.length) continue;
                foreach (edge; 0 .. shape.points.length) {
                    const SDL_FPoint innerStart = shape.points[edge];
                    const SDL_FPoint innerEnd = shape.points[(edge + 1) % shape.points.length];
                    float start = 0.0f;
                    float end = 1.0f;
                    if (!clipSegmentToPolygon(innerStart, innerEnd, trianglePoints, start, end)) continue;

                    foreach (otherShape; 0 .. clipShapes.length) {
                        if (otherShape == shapeIndex) continue;
                        if (!clipSegmentToPolygon(
                            innerStart, innerEnd, clipShapes[otherShape].points, start, end)) {
                            end = start;
                            break;
                        }
                    }
                    if (end - start <= 0.0001f) continue;

                    const SDL_FPoint innerA = SDL_FPoint(
                        innerStart.x + (innerEnd.x - innerStart.x) * start,
                        innerStart.y + (innerEnd.y - innerStart.y) * start);
                    const SDL_FPoint innerB = SDL_FPoint(
                        innerStart.x + (innerEnd.x - innerStart.x) * end,
                        innerStart.y + (innerEnd.y - innerStart.y) * end);
                    const SDL_FPoint outerStart = shape.outerPoints[edge];
                    const SDL_FPoint outerEnd = shape.outerPoints[(edge + 1) % shape.points.length];
                    const SDL_FPoint outerA = SDL_FPoint(
                        outerStart.x + (outerEnd.x - outerStart.x) * start,
                        outerStart.y + (outerEnd.y - outerStart.y) * start);
                    const SDL_FPoint outerB = SDL_FPoint(
                        outerStart.x + (outerEnd.x - outerStart.x) * end,
                        outerStart.y + (outerEnd.y - outerStart.y) * end);
                    SDL_Vertex fringeA = interpolateTriangle(a, b, c, innerA);
                    SDL_Vertex fringeB = interpolateTriangle(a, b, c, innerB);
                    SDL_FColor outerAColor = fringeA.color;
                    SDL_FColor outerBColor = fringeB.color;
                    outerAColor.a = 0.0f;
                    outerBColor.a = 0.0f;
                    SDL_Vertex[] fringe = [
                        fringeA,
                        SDL_Vertex(outerA, outerAColor, fringeA.tex_coord),
                        SDL_Vertex(outerB, outerBColor, fringeB.tex_coord),
                        fringeB,
                    ];
                    foreach (otherShape; 0 .. clipShapes.length) {
                        if (otherShape == shapeIndex) continue;
                        fringe = clipAgainstShape(fringe, clipShapes[otherShape]);
                    }
                    appendPolygonFan(vertices, indices, fringe);
                }
            }
        }
    }

    private static void renderClippedGeometry(SDL_Renderer* renderer, SDL_Texture* texture, SDL_Vertex[] vertices, int[] triangleIndices, ClipShape[] clipShapes, float clipAaWidth) {
        if (clipShapes.length == 0) {
            SDL_RenderGeometry(renderer, texture, vertices.ptr,
                cast(int)vertices.length, triangleIndices.ptr, cast(int)triangleIndices.length);
            return;
        }

        SDL_Vertex[] clippedVertices;
        int[] clippedIndices;
        foreach (triangle; 0 .. triangleIndices.length / 3) {
            SDL_Vertex[] polygon = [
                vertices[triangleIndices[triangle * 3]],
                vertices[triangleIndices[triangle * 3 + 1]],
                vertices[triangleIndices[triangle * 3 + 2]],
            ];
            foreach (shapeIndex, shape; clipShapes) {
                polygon = clipAgainstShape(polygon, shape);
                if (polygon.length < 3) break;
            }
            appendPolygonFan(clippedVertices, clippedIndices, polygon);
        }

        appendClipAaFringes(
            clippedVertices, clippedIndices, vertices, triangleIndices, clipShapes, clipAaWidth);
        if (clippedVertices.length == 0) return;
        SDL_RenderGeometry(renderer, texture, clippedVertices.ptr,
            cast(int)clippedVertices.length, clippedIndices.ptr, cast(int)clippedIndices.length);
    }

    public ClipShape roundedClip(BoxStyle style, Matrix matrix) {
        const Frame frame = style.frame;
        const float x = frame.beginX;
        const float y = frame.beginY;
        const float right = x + frame.width;
        const float bottom = y + frame.height;
        const float[4] resolvedRadii = this.resolveCornerRadii(style.cornerRadius, frame.width, frame.height);
        float[4] radii = [resolvedRadii[2], resolvedRadii[3], resolvedRadii[0], resolvedRadii[1]];
        const float maxRadius = min(frame.width, frame.height) * 0.5f;
        const float radiusInset = maxRadius * 0.0001f;
        foreach (ref radius; radii) {
            // Avoid coincident corner endpoints when the radius reaches half the frame.
            if (radius >= maxRadius && maxRadius > 0.0f) radius = maxRadius - radiusInset;
        }
        ClipShape shape;
        immutable int[4] cornerIndices = [2, 3, 0, 1];

        foreach (cornerPosition; 0 .. 4) {
            const int corner = cornerIndices[cornerPosition];
            const float radius = radii[cornerPosition];
            float cx, cy;
            final switch (cornerPosition) {
                case 0:
                    cx = x + radius;
                    cy = y + radius;
                    break;
                case 1:
                    cx = right - radius;
                    cy = y + radius;
                    break;
                case 2:
                    cx = right - radius;
                    cy = bottom - radius;
                    break;
                case 3:
                    cx = x + radius;
                    cy = bottom - radius;
                    break;
            }

            Vec2[] cornerPoints;
            if (radius > 0.0f) {
                cornerPoints = this.buildCornerPoints(corner, cx, cy, radius, style.cornerRadius.cornerRadiusType);
            } else {
                final switch (cornerPosition) {
                    case 0: cornerPoints = [Vec2(x, y)]; break;
                    case 1: cornerPoints = [Vec2(right, y)]; break;
                    case 2: cornerPoints = [Vec2(right, bottom)]; break;
                    case 3: cornerPoints = [Vec2(x, bottom)]; break;
                }
            }

            foreach (cornerPoint; cornerPoints) {
                const SDL_FPoint point = matrix.apply(cornerPoint.x, cornerPoint.y);
                if (shape.points.length == 0
                    || abs(shape.points[$ - 1].x - point.x) > 0.0001f
                    || abs(shape.points[$ - 1].y - point.y) > 0.0001f) {
                    shape.points ~= point;
                }
            }
        }
        if (shape.points.length > 1
            && abs(shape.points[0].x - shape.points[$ - 1].x) <= 0.0001f
            && abs(shape.points[0].y - shape.points[$ - 1].y) <= 0.0001f) {
            shape.points.length--;
        }
        shape.outerPoints = offsetClipPoints(shape.points, this.cachedAaWidth);
        return shape;
    }

    private float[4] cornerStartAngles;
    private float[4] cornerCosStart;
    private float[4] cornerSinStart;
    private float[4] cornerCosEnd;
    private float[4] cornerSinEnd;
    private float[4] cornerMidCos;
    private float[4] cornerMidSin;

    private SDL_Vertex[] verts;
    private int[] indices;

    private struct TextLine {
        string text;
        float width;
        SDL_Texture* texture;
        float[] glyphOffsets;
    }

    private string cachedText = "";
    private string cachedFontPath = "";
    private float cachedFontSize = 0.0f;
    private int cachedFontWeight = 400;
    private float cachedLetterSpacing = 0.0f;
    private float cachedLineHeight = 0.0f;
    private float cachedNaturalLineHeight = 0.0f;
    private float cachedTextWidth = 0.0f;
    private float cachedTextHeight = 0.0f;
    private TextLine[] textLines;
    private SDL_Vertex[] textLineVertices;
    private int[] textLineIndices;
    private TTF_Font* textFont;
    private Color cachedTextColor = Color(255, 255, 255, 255);

    private struct Vec2 {
        float x;
        float y;
    }

    public this() {
        cornerStartAngles = [0.0f, cast(float)(PI * 0.5), cast(float)PI, cast(float)(PI * 1.5)];

        for (int c = 0; c < 4; ++c) {
            const float a0 = cornerStartAngles[c];
            const float a1 = a0 + cast(float)(PI * 0.5);
            const float mid = (a0 + a1) * 0.5f;
            cornerCosStart[c] = cos(a0);
            cornerSinStart[c] = sin(a0);
            cornerCosEnd[c] = cos(a1);
            cornerSinEnd[c] = sin(a1);
            cornerMidCos[c] = cos(mid);
            cornerMidSin[c] = sin(mid);
        }
    }

    private float[4] resolveCornerRadii(CornerRadius cr, float w, float h) const {
        float maxR = max(0.0f, min(w, h) * 0.5f);
        if (cr.cornerRadiusType == CORNER_RADIUS_TYPE.CIRCLE) {
            return [maxR, maxR, maxR, maxR];
        }

        float[4] raw = [
            max(0.0f, cr.bottomRight),
            max(0.0f, cr.bottomLeft),
            max(0.0f, cr.topLeft),
            max(0.0f, cr.topRight),
        ];

        float topSum = raw[2] + raw[3];
        float bottomSum = raw[1] + raw[0];
        float leftSum = raw[2] + raw[1];
        float rightSum = raw[3] + raw[0];

        float scale = 1.0f;
        if (w > 0.0f) {
            if (topSum > w) scale = min(scale, w / topSum);
            if (bottomSum > w) scale = min(scale, w / bottomSum);
        }
        if (h > 0.0f) {
            if (leftSum > h) scale = min(scale, h / leftSum);
            if (rightSum > h) scale = min(scale, h / rightSum);
        }

        for (int i = 0; i < 4; ++i) {
            raw[i] = min(raw[i] * scale, maxR);
        }
        return raw;
    }

    private void clearTextLines() {
        foreach (ref line; textLines) {
            if (line.texture !is null) {
                SDL_DestroyTexture(line.texture);
                line.texture = null;
            }
        }
        textLines.length = 0;
    }

    private void closeTextFont() {
        if (textFont is null) return;
        TTF_CloseFont(textFont);
        textFont = null;
    }

    private void ensureTextFont(string fontPath, float fontSize, int fontWeight, float lineHeight) {
        const float safeFontSize = max(1.0f, fontSize);
        if (textFont !is null && cachedFontPath == fontPath && cachedFontSize == safeFontSize
            && cachedFontWeight == fontWeight && cachedLineHeight == lineHeight) return;

        this.closeTextFont();

        textFont = TTF_OpenFont(fontPath.toStringz(), safeFontSize);
        if (textFont is null) {
            auto errorPtr = SDL_GetError();
            string errorMessage = errorPtr is null ? "unknown SDL_ttf error" : errorPtr.fromStringz().idup;
            throw new Exception("Unable to load TTF font '" ~ fontPath ~ "': " ~ errorMessage);
        }

        TTF_SetFontStyle(textFont, fontWeight >= 600 ? 1u : 0u);
        if (lineHeight > 0.0f) TTF_SetFontLineSkip(textFont, max(1, cast(int)round(lineHeight)));
        cachedFontPath = fontPath;
        cachedFontSize = safeFontSize;
        cachedFontWeight = fontWeight;
        cachedLineHeight = lineHeight;
    }

    private float measureTextLine(dchar[] characters, float letterSpacing) {
        if (characters.length == 0) return 0.0f;
        const string lineText = characters.toUTF8();
        int width;
        int height;
        if (!TTF_GetStringSize(textFont, lineText.toStringz(), lineText.length, &width, &height)) {
            auto errorPtr = SDL_GetError();
            string errorMessage = errorPtr is null ? "unknown SDL_ttf error" : errorPtr.fromStringz().idup;
            throw new Exception("Unable to measure TTF text: " ~ errorMessage);
        }
        return max(0.0f, cast(float)width + max(0, cast(int)characters.length - 1) * letterSpacing);
    }

    private void appendTextLine(dchar[] characters, float letterSpacing) {
        const string lineText = characters.toUTF8();
        float[] glyphOffsets;
        if (letterSpacing != 0.0f && characters.length > 1) {
            dchar[] prefix;
            glyphOffsets ~= 0.0f;
            foreach (character; characters) {
                prefix ~= character;
                const string prefixText = prefix.toUTF8();
                int width;
                int height;
                if (!TTF_GetStringSize(textFont, prefixText.toStringz(), prefixText.length, &width, &height)) {
                    auto errorPtr = SDL_GetError();
                    string errorMessage = errorPtr is null ? "unknown SDL_ttf error" : errorPtr.fromStringz().idup;
                    throw new Exception("Unable to measure TTF glyph position: " ~ errorMessage);
                }
                glyphOffsets ~= cast(float)width;
            }
        }
        textLines ~= TextLine(lineText, measureTextLine(characters, letterSpacing), null, glyphOffsets);
    }

    private void appendWrappedWord(ref dchar[] line, dchar[] word, float letterSpacing, bool wrap, float maxWidth) {
        if (word.length == 0) return;
        dchar[] candidate;
        if (line.length > 0) candidate = line ~ ' ' ~ word;
        else candidate = word;

        if (wrap && line.length > 0 && measureTextLine(candidate, letterSpacing) > maxWidth) {
            appendTextLine(line, letterSpacing);
            line.length = 0;
            candidate = word;
        }

        if (wrap && measureTextLine(candidate, letterSpacing) > maxWidth) {
            foreach (character; word) {
                candidate = line ~ character;
                if (line.length > 0 && measureTextLine(candidate, letterSpacing) > maxWidth) {
                    appendTextLine(line, letterSpacing);
                    line.length = 0;
                }
                line ~= character;
            }
        } else {
            line = candidate;
        }
    }

    public Frame calculateText(string text, string fontPath, float fontSize, int fontWeight, float letterSpacing, float lineHeight, bool wrap, float maxWidth, Color textColor = Color(255, 255, 255, 255)) {
        this.clearTextLines();
        cachedText = text;
        cachedTextColor = textColor;

        if (text.length == 0) {
            cachedTextWidth = 0.0f;
            cachedTextHeight = 0.0f;
            return Frame(0.0f, 0.0f, 0.0f, 0.0f);
        }

        this.ensureTextFont(fontPath, fontSize, fontWeight, lineHeight);
        scope(exit) this.closeTextFont();
        cachedLetterSpacing = letterSpacing;
        cachedNaturalLineHeight = cast(float)TTF_GetFontLineSkip(textFont);
        const bool shouldWrap = wrap && maxWidth.isFinite;
        const float wrapWidth = max(0.0f, maxWidth);
        dchar[] line;
        dchar[] word;
        const dchar[] characters = text.toUTF32();
        bool skipLineFeed = false;
        foreach (character; characters) {
            if (skipLineFeed && character == '\n') {
                skipLineFeed = false;
                continue;
            }
            skipLineFeed = false;
            if (character == '\n' || character == '\r') {
                this.appendWrappedWord(line, word, letterSpacing, shouldWrap, wrapWidth);
                word.length = 0;
                this.appendTextLine(line, letterSpacing);
                line.length = 0;
                skipLineFeed = character == '\r';
            } else if (character == ' ' || character == '\t') {
                this.appendWrappedWord(line, word, letterSpacing, shouldWrap, wrapWidth);
                word.length = 0;
            } else {
                word ~= character;
            }
        }
        this.appendWrappedWord(line, word, letterSpacing, shouldWrap, wrapWidth);
        this.appendTextLine(line, letterSpacing);

        cachedTextWidth = 0.0f;
        foreach (ref textLine; textLines) cachedTextWidth = max(cachedTextWidth, textLine.width);
        const float actualLineHeight = lineHeight > 0.0f ? max(1.0f, lineHeight) : cachedNaturalLineHeight;
        cachedTextHeight = actualLineHeight * textLines.length;
        return Frame(0.0f, 0.0f, cachedTextWidth, cachedTextHeight);
    }

    private bool applyClip(SDL_Renderer* renderer, BoxStyle style, Matrix matrix) {
        const crop = style.crop;
        if (crop.fromEndX <= 0.0f && crop.fromEndY <= 0.0f) return false;

        const frame = style.frame;
        const float right = frame.beginX + max(0.0f, frame.width - crop.fromEndX);
        const float bottom = frame.beginY + max(0.0f, frame.height - crop.fromEndY);

        SDL_FPoint[4] corners = [
            matrix.apply(frame.beginX, frame.beginY), matrix.apply(right, frame.beginY),
            matrix.apply(right, bottom), matrix.apply(frame.beginX, bottom),
        ];
        float minX = corners[0].x, maxX = corners[0].x;
        float minY = corners[0].y, maxY = corners[0].y;
        foreach (corner; corners) {
            minX = min(minX, corner.x);
            maxX = max(maxX, corner.x);
            minY = min(minY, corner.y);
            maxY = max(maxY, corner.y);
        }

        SDL_Rect clip = SDL_Rect(cast(int)floor(minX), cast(int)floor(minY),
            cast(int)(maxX - minX), cast(int)(maxY - minY));
        SDL_SetRenderClipRect(renderer, &clip);
        return true;
    }

    private void createTextTexture(SDL_Renderer* renderer, ref TextLine line) {
        if (line.text.length == 0 || line.texture !is null) return;
        SDL_Color color = SDL_Color(255, 255, 255, 255);
        auto surface = TTF_RenderText_Blended(textFont, line.text.toStringz(), line.text.length, color);
        if (surface is null) {
            auto errorPtr = SDL_GetError();
            string errorMessage = errorPtr is null ? "unknown SDL_ttf error" : errorPtr.fromStringz().idup;
            throw new Exception("Unable to render TTF text: " ~ errorMessage);
        }
        scope(exit) SDL_DestroySurface(surface);
        line.texture = SDL_CreateTextureFromSurface(renderer, surface);
        if (line.texture is null) this.throwSDLError();
        SDL_SetTextureBlendMode(line.texture, SDL_BLENDMODE_BLEND);
        SDL_SetTextureScaleMode(line.texture, SDL_SCALEMODE_LINEAR);
    }

    public void renderText(SDL_Renderer* renderer, BoxStyle style, Matrix matrix, float opacity = 1.0f, ClipShape[] clipShapes = null) {
        if (renderer is null || cachedText.length == 0) return;

        const frame = style.frame;
        if (frame.width <= 0.0f || frame.height <= 0.0f) return;

        const float padLeft = max(0.0f, style.padding.left);
        const float padRight = max(0.0f, style.padding.right);
        const float padTop = max(0.0f, style.padding.top);
        const float padBottom = max(0.0f, style.padding.bottom);

        const float innerW = max(0.0f, frame.width - padLeft - padRight);
        const float innerH = max(0.0f, frame.height - padTop - padBottom);
        const float op = clamp(opacity, 0.0f, 1.0f);
        SDL_FColor color = toFColor(cachedTextColor);
        color.a *= op;
        bool needsFont = false;
        foreach (line; textLines) {
            if (line.text.length > 0 && line.texture is null) {
                needsFont = true;
                break;
            }
        }
        if (needsFont) {
            this.ensureTextFont(cachedFontPath, cachedFontSize, cachedFontWeight, cachedLineHeight);
        }
        scope(exit) if (needsFont) this.closeTextFont();

        const float naturalLineHeight = cachedNaturalLineHeight;
        const float actualLineHeight = cachedLineHeight > 0.0f ? max(1.0f, cachedLineHeight) : naturalLineHeight;
        const float startY = round(frame.beginY + padTop + max(0.0f, (innerH - cachedTextHeight) * 0.5f));

        const bool clipped = applyClip(renderer, style, matrix);
        scope(exit) if (clipped) SDL_SetRenderClipRect(renderer, null);

        foreach (index, ref line; textLines) {
            if (line.text.length == 0) continue;
            this.createTextTexture(renderer, line);

            float offsetX = 0.0f;
            const float freeW = max(0.0f, innerW - line.width);
            final switch (style.textAlign) {
                case TEXT_ALIGN.LEFT:
                    break;
                case TEXT_ALIGN.CENTER:
                    offsetX = freeW * 0.5f;
                    break;
                case TEXT_ALIGN.RIGHT:
                case TEXT_ALIGN.JUSTIFY:
                    offsetX = freeW;
                    break;
            }

            const float x = round(frame.beginX + padLeft + offsetX);
            const float y = round(startY + index * actualLineHeight);
            const float right = x + line.width;
            const float bottom = y + naturalLineHeight;
            if (cachedLetterSpacing != 0.0f && line.glyphOffsets.length > 1
                && line.glyphOffsets[$ - 1] > 0.0f) {
                const size_t glyphCount = line.glyphOffsets.length - 1;
                textLineVertices.length = glyphCount * 4;
                textLineIndices.length = glyphCount * 6;
                const float sourceWidth = line.glyphOffsets[$ - 1];
                foreach (glyph; 0 .. glyphCount) {
                    const float start = line.glyphOffsets[glyph];
                    const float end = line.glyphOffsets[glyph + 1];
                    const float glyphX = x + start + glyph * cachedLetterSpacing;
                    const float glyphRight = x + end + glyph * cachedLetterSpacing;
                    const float u0 = start / sourceWidth;
                    const float u1 = end / sourceWidth;
                    const size_t vertex = glyph * 4;
                    const size_t indexOffset = glyph * 6;
                    textLineVertices[vertex] = SDL_Vertex(matrix.apply(glyphX, y), color, SDL_FPoint(u0, 0.0f));
                    textLineVertices[vertex + 1] = SDL_Vertex(matrix.apply(glyphRight, y), color, SDL_FPoint(u1, 0.0f));
                    textLineVertices[vertex + 2] = SDL_Vertex(matrix.apply(glyphRight, bottom), color, SDL_FPoint(u1, 1.0f));
                    textLineVertices[vertex + 3] = SDL_Vertex(matrix.apply(glyphX, bottom), color, SDL_FPoint(u0, 1.0f));
                    textLineIndices[indexOffset] = cast(int)vertex;
                    textLineIndices[indexOffset + 1] = cast(int)(vertex + 1);
                    textLineIndices[indexOffset + 2] = cast(int)(vertex + 2);
                    textLineIndices[indexOffset + 3] = cast(int)vertex;
                    textLineIndices[indexOffset + 4] = cast(int)(vertex + 2);
                    textLineIndices[indexOffset + 5] = cast(int)(vertex + 3);
                }
                renderClippedGeometry(renderer, line.texture, textLineVertices, textLineIndices,
                    clipShapes, cachedAaWidth);
            } else {
                SDL_Vertex[4] quad = [
                    SDL_Vertex(matrix.apply(x, y), color, SDL_FPoint(0.0f, 0.0f)),
                    SDL_Vertex(matrix.apply(right, y), color, SDL_FPoint(1.0f, 0.0f)),
                    SDL_Vertex(matrix.apply(right, bottom), color, SDL_FPoint(1.0f, 1.0f)),
                    SDL_Vertex(matrix.apply(x, bottom), color, SDL_FPoint(0.0f, 1.0f)),
                ];
                int[6] quadIndices = [0, 1, 2, 0, 2, 3];
                renderClippedGeometry(renderer, line.texture, quad[], quadIndices[], clipShapes, cachedAaWidth);
            }
        }
    }

    private void throwSDLError() {
        auto errorPtr = SDL_GetError();
        string errorMessage;
        if (errorPtr !is null) errorMessage = errorPtr.fromStringz().idup;
        else errorMessage = "Unexpected SDL Error";
        throw new Exception("SDL: " ~ errorMessage);
    }

    private static SDL_FColor toFColor(Color color) {
        return SDL_FColor(color.red / 255.0f, color.green / 255.0f, color.blue / 255.0f, color.alpha / 255.0f);
    }

    public void calculateRenderStyle(BoxStyle style) {
        const float rBase = style.backgroundColor.red / 255.0f;
        const float gBase = style.backgroundColor.green / 255.0f;
        const float bBase = style.backgroundColor.blue / 255.0f;
        baseAlpha = style.backgroundColor.alpha / 255.0f;

        solidColor = SDL_FColor(rBase, gBase, bBase, baseAlpha);
        edgeOuterColor = SDL_FColor(rBase, gBase, bBase, 0.0f);

        cachedCornerType = style.cornerRadius.cornerRadiusType;
        cachedExponent = cachedCornerType == CORNER_RADIUS_TYPE.SQUIRCLE ? 2.0f / 2.6f : 1.0f;

        const float maxCornerInput = max(
            max(style.cornerRadius.bottomRight, style.cornerRadius.bottomLeft),
            max(style.cornerRadius.topLeft, style.cornerRadius.topRight));
        const float refRadius = cachedCornerType == CORNER_RADIUS_TYPE.CIRCLE
            ? 32.0f
            : clamp(maxCornerInput, 0.0f, 64.0f);
        cachedSegs = cast(int)clamp(floor(refRadius * 2.0f), 16.0f, 64.0f);

        if (cachedCornerType == CORNER_RADIUS_TYPE.CUT) return;

        const float step = cast(float)(PI * 0.5) / cachedSegs;
        for (int c = 0; c < 4; ++c) {
            unitPoints[c].length = cachedSegs + 1;
            for (int i = 0; i <= cachedSegs; ++i) {
                const float ang = cornerStartAngles[c] + step * i;
                const float cs = cos(ang);
                const float sn = sin(ang);
                unitPoints[c][i] = UnitPoint(
                    sgnf(cs) * pow(abs(cs), cachedExponent),
                    sgnf(sn) * pow(abs(sn), cachedExponent));
            }
        }
    }

    private Vec2[] buildCornerPoints(int c, float cx, float cy, float rc, CORNER_RADIUS_TYPE cornerType) const {
        if (rc <= 0.0f) {
            return [Vec2(cx, cy)];
        }

        if (cornerType == CORNER_RADIUS_TYPE.CUT) {
            return [
                Vec2(cx + cornerCosStart[c] * rc, cy + cornerSinStart[c] * rc),
                Vec2(cx + cornerCosEnd[c] * rc, cy + cornerSinEnd[c] * rc),
            ];
        }

        if (cornerType == cachedCornerType && unitPoints[c].length == cachedSegs + 1 && cachedSegs > 0) {
            Vec2[] pts = new Vec2[cachedSegs + 1];
            for (int i = 0; i <= cachedSegs; ++i) {
                pts[i] = Vec2(cx + unitPoints[c][i].x * rc, cy + unitPoints[c][i].y * rc);
            }
            return pts;
        }

        const int segs = max(4, cachedSegs);
        const float expVal = cornerType == CORNER_RADIUS_TYPE.SQUIRCLE ? 2.0f / 2.6f : 1.0f;
        const float step = cast(float)(PI * 0.5) / segs;
        Vec2[] pts = new Vec2[segs + 1];
        for (int i = 0; i <= segs; ++i) {
            const float ang = cornerStartAngles[c] + step * i;
            const float cs = cos(ang);
            const float sn = sin(ang);
            pts[i] = Vec2(
                cx + sgnf(cs) * pow(abs(cs), expVal) * rc,
                cy + sgnf(sn) * pow(abs(sn), expVal) * rc);
        }
        return pts;
    }

    private void addBorderCornerBand(int c, float outerCx, float outerCy, float outerR, float innerCx, float innerCy, float innerR, CORNER_RADIUS_TYPE cornerType, SDL_FColor color) {
        if (outerR <= 0.0f) return;

        Vec2[] outerPts = buildCornerPoints(c, outerCx, outerCy, outerR, cornerType);
        if (outerPts.length < 2) return;

        if (innerR <= 0.0f) {
            const int pivot = addVertex(innerCx, innerCy, color);
            const int ringStart = cast(int)verts.length;
            foreach (p; outerPts) addVertex(p.x, p.y, color);
            for (int i = 0; i + 1 < cast(int)outerPts.length; ++i) {
                indices ~= [pivot, ringStart + i, ringStart + i + 1];
            }
            return;
        }

        Vec2[] innerPts = buildCornerPoints(c, innerCx, innerCy, innerR, cornerType);
        const int nOuter = cast(int)outerPts.length - 1;
        const int nInner = cast(int)innerPts.length - 1;
        const int steps = max(nOuter, nInner);

        for (int s = 0; s < steps; ++s) {
            const int o0 = (s * nOuter) / steps;
            const int o1 = ((s + 1) * nOuter) / steps;
            const int i0 = (s * nInner) / steps;
            const int i1 = ((s + 1) * nInner) / steps;

            const int base = addVertex(outerPts[o0].x, outerPts[o0].y, color);
            addVertex(outerPts[o1].x, outerPts[o1].y, color);
            addVertex(innerPts[i1].x, innerPts[i1].y, color);
            addVertex(innerPts[i0].x, innerPts[i0].y, color);
            indices ~= [base, base + 1, base + 2, base, base + 2, base + 3];
        }
    }

    private void addBorder(BoxStyle style, float opacity = 1.0f) {
        const float x = style.frame.beginX;
        const float y = style.frame.beginY;
        const float w = style.frame.width;
        const float h = style.frame.height;
        if (w <= 0.0f || h <= 0.0f) return;

        const float topW = max(0.0f, style.border.top.width);
        const float rightW = max(0.0f, style.border.right.width);
        const float bottomW = max(0.0f, style.border.bottom.width);
        const float leftW = max(0.0f, style.border.left.width);

        const bool hasTop = topW > 0.0f && style.border.top.color.alpha > 0;
        const bool hasRight = rightW > 0.0f && style.border.right.color.alpha > 0;
        const bool hasBottom = bottomW > 0.0f && style.border.bottom.color.alpha > 0;
        const bool hasLeft = leftW > 0.0f && style.border.left.color.alpha > 0;

        if (!hasTop && !hasRight && !hasBottom && !hasLeft) return;

        const CORNER_RADIUS_TYPE cornerType = style.cornerRadius.cornerRadiusType;
        float[4] outerR = resolveCornerRadii(style.cornerRadius, w, h);
        const float rBR = outerR[0];
        const float rBL = outerR[1];
        const float rTL = outerR[2];
        const float rTR = outerR[3];

        const float innerX = x + leftW;
        const float innerY = y + topW;
        const float innerW = max(0.0f, w - leftW - rightW);
        const float innerH = max(0.0f, h - topW - bottomW);
        const float maxInnerR = min(innerW, innerH) * 0.5f;

        float[4] innerR = [
            clamp(rBR - max(rightW, bottomW), 0.0f, maxInnerR),
            clamp(rBL - max(leftW, bottomW), 0.0f, maxInnerR),
            clamp(rTL - max(leftW, topW), 0.0f, maxInnerR),
            clamp(rTR - max(rightW, topW), 0.0f, maxInnerR),
        ];

        const float op = clamp(opacity, 0.0f, 1.0f);
        SDL_FColor topCol = toFColor(style.border.top.color);       topCol.a *= op;
        SDL_FColor rightCol = toFColor(style.border.right.color);   rightCol.a *= op;
        SDL_FColor bottomCol = toFColor(style.border.bottom.color); bottomCol.a *= op;
        SDL_FColor leftCol = toFColor(style.border.left.color);     leftCol.a *= op;

        if (hasTop) {
            const float sx0 = x + rTL;
            const float sx1 = x + w - rTR;
            if (sx1 > sx0) addQuad(sx0, y, sx1, y + topW, topCol);
        }
        if (hasBottom) {
            const float sx0 = x + rBL;
            const float sx1 = x + w - rBR;
            if (sx1 > sx0) addQuad(sx0, y + h - bottomW, sx1, y + h, bottomCol);
        }
        if (hasLeft) {
            const float sy0 = y + rTL;
            const float sy1 = y + h - rBL;
            if (sy1 > sy0) addQuad(x, sy0, x + leftW, sy1, leftCol);
        }
        if (hasRight) {
            const float sy0 = y + rTR;
            const float sy1 = y + h - rBR;
            if (sy1 > sy0) addQuad(x + w - rightW, sy0, x + w, sy1, rightCol);
        }

        struct CornerSpec {
            int idx;
            float ox;
            float oy;
            float oR;
            float ix;
            float iy;
            float iR;
            bool active;
            SDL_FColor color;
        }

        CornerSpec[4] specs = [
            CornerSpec(0, x + w - rBR, y + h - rBR, rBR,
                innerX + innerW - innerR[0], innerY + innerH - innerR[0], innerR[0],
                (hasRight || hasBottom) && rBR > 0.0f, rightCol.a >= bottomCol.a ? rightCol : bottomCol),
            CornerSpec(1, x + rBL, y + h - rBL, rBL,
                innerX + innerR[1], innerY + innerH - innerR[1], innerR[1],
                (hasLeft || hasBottom) && rBL > 0.0f, leftCol.a >= bottomCol.a ? leftCol : bottomCol),
            CornerSpec(2, x + rTL, y + rTL, rTL,
                innerX + innerR[2], innerY + innerR[2], innerR[2],
                (hasLeft || hasTop) && rTL > 0.0f, leftCol.a >= topCol.a ? leftCol : topCol),
            CornerSpec(3, x + w - rTR, y + rTR, rTR,
                innerX + innerW - innerR[3], innerY + innerR[3], innerR[3],
                (hasRight || hasTop) && rTR > 0.0f, rightCol.a >= topCol.a ? rightCol : topCol),
        ];

        foreach (spec; specs) {
            if (!spec.active) continue;
            addBorderCornerBand(
                spec.idx,
                spec.ox, spec.oy, spec.oR,
                spec.ix, spec.iy, spec.iR,
                cornerType,
                spec.color
            );
        }
    }

    private int addVertex(float x, float y, SDL_FColor color) {
        int index = cast(int)verts.length;
        verts ~= SDL_Vertex(SDL_FPoint(x, y), color, SDL_FPoint(0.0f, 0.0f));
        return index;
    }

    private void addQuad(float x0, float y0, float x1, float y1, SDL_FColor color) {
        if (x1 <= x0 || y1 <= y0) return;
        const int b = addVertex(x0, y0, color);
        addVertex(x1, y0, color);
        addVertex(x1, y1, color);
        addVertex(x0, y1, color);
        indices ~= [b, b + 1, b + 2, b, b + 2, b + 3];
    }

    private void addEdgeAa(float x0, float y0, float x1, float y1, float nx, float ny) {
        if (x1 == x0 && y1 == y0) return;
        const int b = addVertex(x0, y0, solidColor);
        addVertex(x1, y1, solidColor);
        addVertex(x1 + nx * cachedAaWidth, y1 + ny * cachedAaWidth, edgeOuterColor);
        addVertex(x0 + nx * cachedAaWidth, y0 + ny * cachedAaWidth, edgeOuterColor);
        indices ~= [b, b + 1, b + 2, b, b + 2, b + 3];
    }

    private void addCutCorner(int c, float cx, float cy, float rc) {
        const float p0x = cx + cornerCosStart[c] * rc;
        const float p0y = cy + cornerSinStart[c] * rc;
        const float p1x = cx + cornerCosEnd[c] * rc;
        const float p1y = cy + cornerSinEnd[c] * rc;
        const float nx = cornerMidCos[c] * cachedAaWidth;
        const float ny = cornerMidSin[c] * cachedAaWidth;

        const int center = addVertex(cx, cy, solidColor);
        const int v0 = addVertex(p0x, p0y, solidColor);
        const int v1 = addVertex(p1x, p1y, solidColor);
        const int o0 = addVertex(p0x + nx, p0y + ny, edgeOuterColor);
        const int o1 = addVertex(p1x + nx, p1y + ny, edgeOuterColor);
        indices ~= [center, v0, v1, v0, o0, o1, v0, o1, v1];
    }

    private void addCurvedCorner(int c, float cx, float cy, float rc) {
        const float outerR = rc + cachedAaWidth;
        const int center = addVertex(cx, cy, solidColor);
        const int inner = cast(int)verts.length;
        const int outer = inner + cachedSegs + 1;

        foreach (up; unitPoints[c]) addVertex(cx + up.x * rc, cy + up.y * rc, solidColor);
        foreach (up; unitPoints[c]) addVertex(cx + up.x * outerR, cy + up.y * outerR, edgeOuterColor);

        for (int i = 0; i < cachedSegs; ++i) {
            indices ~= [center, inner + i, inner + i + 1];
            indices ~= [inner + i, outer + i, outer + i + 1, inner + i, outer + i + 1, inner + i + 1];
        }
    }

    private void addFill(Frame frame, CornerRadius cornerRadius) {
        const float x = frame.beginX;
        const float y = frame.beginY;
        const float w = frame.width;
        const float h = frame.height;
        if (w <= 0.0f || h <= 0.0f) return;

        float[4] r = resolveCornerRadii(cornerRadius, w, h);
        const float rBR = r[0];
        const float rBL = r[1];
        const float rTL = r[2];
        const float rTR = r[3];

        const float topEdgeY = y + max(rTL, rTR);
        const float bottomEdgeY = y + h - max(rBL, rBR);
        const float leftEdgeX = x + max(rTL, rBL);
        const float rightEdgeX = x + w - max(rTR, rBR);

        if (rBR <= 0.0f && rBL <= 0.0f && rTL <= 0.0f && rTR <= 0.0f) {
            addQuad(x, y, x + w, y + h, solidColor);
        } else {
            addQuad(leftEdgeX, topEdgeY, rightEdgeX, bottomEdgeY, solidColor);
            addQuad(x + rTL, y, x + w - rTR, topEdgeY, solidColor);
            addQuad(x + rBL, bottomEdgeY, x + w - rBR, y + h, solidColor);
            addQuad(x, y + rTL, leftEdgeX, y + h - rBL, solidColor);
            addQuad(rightEdgeX, y + rTR, x + w, y + h - rBR, solidColor);
        }

        if (x + w - rTR > x + rTL) addEdgeAa(x + rTL, y, x + w - rTR, y, 0.0f, -1.0f);
        if (x + w - rBR > x + rBL) addEdgeAa(x + w - rBR, y + h, x + rBL, y + h, 0.0f, 1.0f);
        if (y + h - rBR > y + rTR) addEdgeAa(x + w, y + rTR, x + w, y + h - rBR, 1.0f, 0.0f);
        if (y + h - rBL > y + rTL) addEdgeAa(x, y + h - rBL, x, y + rTL, -1.0f, 0.0f);

        float[4] cx = [x + w - rBR, x + rBL, x + rTL, x + w - rTR];
        float[4] cy = [y + h - rBR, y + h - rBL, y + rTL, y + rTR];

        for (int c = 0; c < 4; ++c) {
            if (r[c] <= 0.0f) continue;
            if (cachedCornerType == CORNER_RADIUS_TYPE.CUT) addCutCorner(c, cx[c], cy[c], r[c]);
            else addCurvedCorner(c, cx[c], cy[c], r[c]);
        }
    }

    private void addShadow(BoxStyle style, float opacity = 1.0f) {
        const Shadow shadow = style.shadow;
        if (shadow.color.alpha == 0) return;

        const SDL_FColor previousSolid = solidColor;
        const SDL_FColor previousEdge = edgeOuterColor;
        const float previousAa = cachedAaWidth;
        scope(exit) {
            solidColor = previousSolid;
            edgeOuterColor = previousEdge;
            cachedAaWidth = previousAa;
        }

        const float soft = cachedCornerType == CORNER_RADIUS_TYPE.CUT ? 0.0f : max(0.0f, shadow.blur);
        const float inset = min(soft * 0.5f, min(style.frame.width, style.frame.height) * 0.5f);

        Frame frame = style.frame;
        frame.beginX += shadow.offsetX + inset;
        frame.beginY += shadow.offsetY + inset;
        frame.width -= inset * 2.0f;
        frame.height -= inset * 2.0f;

        CornerRadius radius = style.cornerRadius;
        radius.topLeft = max(radius.topLeft, inset);
        radius.topRight = max(radius.topRight, inset);
        radius.bottomLeft = max(radius.bottomLeft, inset);
        radius.bottomRight = max(radius.bottomRight, inset);

        const float op = clamp(opacity, 0.0f, 1.0f);
        solidColor = toFColor(shadow.color);
        solidColor.a *= op;
        edgeOuterColor = SDL_FColor(solidColor.r, solidColor.g, solidColor.b, 0.0f);
        cachedAaWidth = max(previousAa, soft);

        addFill(frame, radius);
    }

    public void render(SDL_Renderer* renderer, BoxStyle style, Matrix matrix, float opacity = 1.0f, ClipShape[] clipShapes = null) {
        if (renderer is null) return;
        if (style.frame.width <= 0.0f || style.frame.height <= 0.0f) return;

        const float op = clamp(opacity, 0.0f, 1.0f);
        if (op <= 0.0f) return;

        verts.length = 0;
        verts.assumeSafeAppend();
        indices.length = 0;
        indices.assumeSafeAppend();

        const SDL_FColor prevSolid = solidColor;
        const SDL_FColor prevEdge = edgeOuterColor;
        scope(exit) {
            solidColor = prevSolid;
            edgeOuterColor = prevEdge;
        }

        addShadow(style, op);
        if (baseAlpha > 0.0f) {
            solidColor.a *= op;
            edgeOuterColor.a *= op;
            addFill(style.frame, style.cornerRadius);
        }
        addBorder(style, op);

        if (verts.length == 0 || indices.length == 0) return;

        foreach (ref vertex; verts) vertex.position = matrix.apply(vertex.position.x, vertex.position.y);

        const bool clipped = applyClip(renderer, style, matrix);
        scope(exit) if (clipped) SDL_SetRenderClipRect(renderer, null);

        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        renderClippedGeometry(renderer, null, verts, indices, clipShapes, cachedAaWidth);
    }
}