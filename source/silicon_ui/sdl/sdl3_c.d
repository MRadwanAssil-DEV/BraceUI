/*

#include <stdint.h>
#include <SDL3/SDL.h>

uint64_t silicon_sdl_window_resizable(void) {
    return (uint64_t)SDL_WINDOW_RESIZABLE;
}

bool silicon_sdl_init_video(void) {
    return SDL_Init(SDL_INIT_VIDEO);
}

*/

module silicon_ui.sdl.sdl3_c;
public import bindbc.sdl;
