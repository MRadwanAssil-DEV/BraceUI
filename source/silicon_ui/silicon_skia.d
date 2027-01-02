module silicon.silicon_skia;

struct SkCanvasHandle;
struct SkFaceHandle;
struct SkImageHandle;
struct SkSvgHandle;

alias Canvas = SkCanvasHandle*;

extern (C) nothrow @nogc {
    alias UiGetProc = void* function(const(char)* name);

    void* ui_gl_new(UiGetProc getProc);
    void ui_gl_free(void* context);
    void* ui_surface_new(void* context, int width, int height, int stencil);
    void ui_surface_free(void* surface);
    Canvas ui_surface_canvas(void* surface);
    void ui_flush(void* context);

    void ui_save(Canvas c);
    void ui_restore(Canvas c);
    void ui_clear(Canvas c, uint color);
    void ui_concat(Canvas c, float a, float b, float cc, float d, float tx, float ty);
    void ui_clip_rect(Canvas c, float x, float y, float w, float h);
    void ui_clip_shape(Canvas c, float x, float y, float w, float h, const(float)* radii, int type);
    void ui_shape(Canvas c, float x, float y, float w, float h, const(float)* radii, int type, uint color, float blur);
    void ui_border(Canvas c, float x, float y, float w, float h, const(float)* radii, int type,
        const(float)* widths, const(uint)* colors);
    void ui_circle(Canvas c, float x, float y, float radius, uint color);

    SkFaceHandle* ui_face_default(int weight);
    SkFaceHandle* ui_face_data(const(void)* bytes, size_t length);
    float ui_text_width(SkFaceHandle* face, float size, const(char)* text, size_t length);
    void ui_font_metrics(SkFaceHandle* face, float size, float* ascent, float* descent, float* leading);
    void ui_text(Canvas c, SkFaceHandle* face, float size, const(char)* text, size_t length, float x, float y, uint color);

    SkImageHandle* ui_image_new(const(void)* bytes, size_t length);
    void ui_image_size(SkImageHandle* image, float* w, float* h);
    void ui_image_draw(Canvas c, SkImageHandle* image, float x, float y, float w, float h, uint tint, int mode, float alpha);
    SkSvgHandle* ui_svg_new(const(void)* bytes, size_t length);
    void ui_svg_size(SkSvgHandle* svg, float* w, float* h);
    void ui_svg_draw(Canvas c, SkSvgHandle* svg, float x, float y, float w, float h, uint tint, int mode, float alpha);
}
