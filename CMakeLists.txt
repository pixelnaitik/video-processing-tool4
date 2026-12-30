cmake_minimum_required(VERSION 3.16)
project(video_processing_tool C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)

set(DEPS_DIR "${CMAKE_CURRENT_SOURCE_DIR}/deps")
set(FFMPEG_DIR "${DEPS_DIR}/ffmpeg")
set(GLFW_DIR "${DEPS_DIR}/glfw")

add_library(cimgui_unity STATIC
    src/cimgui_unity.cpp
)
target_include_directories(cimgui_unity PUBLIC
    src/vendor/cimgui
    src/vendor/cimgui/imgui
    src/vendor/cimgui/imgui/backends
    "${GLFW_DIR}/include"
)

set(VPT_SOURCES src/main.c src/vendor/cJSON.c)
if(WIN32)
    enable_language(RC)
    list(APPEND VPT_SOURCES src/app.rc)
    add_executable(video-processing-tool WIN32 ${VPT_SOURCES})
else()
    add_executable(video-processing-tool ${VPT_SOURCES})
endif()

target_include_directories(video-processing-tool PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    src
    src/vendor
    src/vendor/cimgui
    "${GLFW_DIR}/include"
    "${FFMPEG_DIR}/include"
)

target_compile_options(video-processing-tool PRIVATE
    -Wformat
    -Wformat-security
)

target_compile_definitions(video-processing-tool PRIVATE
    MINIAUDIO_IMPLEMENTATION
    VE_HW_ENABLE_DECODE
    CIMGUI_USE_GLFW
    CIMGUI_USE_OPENGL3
)

target_link_directories(video-processing-tool PRIVATE
    "${GLFW_DIR}/lib-mingw-w64"
    "${FFMPEG_DIR}/lib"
)

target_link_libraries(video-processing-tool PRIVATE
    cimgui_unity
    glfw3
    avformat
    avcodec
    avfilter
    avutil
    swscale
    swresample
    pthread
    m
)

if(WIN32)
    if(MINGW)
        target_link_options(video-processing-tool PRIVATE -mwindows)
    endif()
    target_link_libraries(video-processing-tool PRIVATE
        opengl32
        gdi32
        dwmapi
        comdlg32
        ole32
        shell32
        uuid
        winmm
        ws2_32
        shlwapi
        version
        imm32
    )
    file(GLOB FFMPEG_DLLS "${FFMPEG_DIR}/bin/*.dll")
    foreach(DLL ${FFMPEG_DLLS})
        add_custom_command(TARGET video-processing-tool POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${DLL}" "$<TARGET_FILE_DIR:video-processing-tool>"
        )
    endforeach()
    # Copy bundled ffmpeg.exe so the Repair tab works standalone on any PC
    if(EXISTS "${FFMPEG_DIR}/bin/ffmpeg.exe")
        add_custom_command(TARGET video-processing-tool POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${FFMPEG_DIR}/bin/ffmpeg.exe" "$<TARGET_FILE_DIR:video-processing-tool>"
        )
    endif()
    # Copy MinGW runtime DLLs so the executable launches standalone from Explorer
    if(MINGW)
        get_filename_component(MINGW_BIN_DIR "${CMAKE_C_COMPILER}" DIRECTORY)
        foreach(RT_DLL libwinpthread-1.dll libgcc_s_seh-1.dll libstdc++-6.dll)
            if(EXISTS "${MINGW_BIN_DIR}/${RT_DLL}")
                add_custom_command(TARGET video-processing-tool POST_BUILD
                    COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${MINGW_BIN_DIR}/${RT_DLL}" "$<TARGET_FILE_DIR:video-processing-tool>"
                )
            endif()
        endforeach()
    endif()
    # Copy local Mesa3D OpenGL fallback DLLs if present (for PCs without OpenGL ICD)
    file(GLOB MESA_DLLS "${DEPS_DIR}/mesa/*.dll")
    foreach(M_DLL ${MESA_DLLS})
        add_custom_command(TARGET video-processing-tool POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${M_DLL}" "$<TARGET_FILE_DIR:video-processing-tool>"
        )
    endforeach()
    # Copy open-source license notices alongside the release binary
    foreach(DOC LICENSE THIRD_PARTY_NOTICES.md)
        if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${DOC}")
            add_custom_command(TARGET video-processing-tool POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different
                    "${CMAKE_CURRENT_SOURCE_DIR}/${DOC}" "$<TARGET_FILE_DIR:video-processing-tool>"
            )
        endif()
    endforeach()
endif()

# Phase 5: Pure-C unit test suite (no FFmpeg/GL dependency)
enable_testing()
add_executable(test_ve
    tests/test_ve.c
    src/ve/ve_dsl.c
    src/ve/ve_ops.c
    src/ve/ve_plan.c
)
target_include_directories(test_ve PRIVATE src)
target_link_libraries(test_ve PRIVATE m)
add_test(NAME ve_unit_tests COMMAND test_ve)
