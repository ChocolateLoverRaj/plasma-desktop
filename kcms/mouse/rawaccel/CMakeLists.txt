# // krazy:excludeall=copyright,license

if (BUILD_KCM_MOUSE_KWIN_WAYLAND)
    target_sources(kcm_mouse
        PUBLIC
            accel-classic.hpp
            accel-jump.hpp
            accel-lookup.hpp
            accel-natural.hpp
            accel-noaccel.hpp
            accel-power.hpp
            accel-synchronous.hpp
            accel-union.hpp
            math-vec2.hpp
            rawaccel-base.hpp
            utility.hpp
    )
    target_compile_definitions(kcm_mouse
        PRIVATE
            __forceinline=inline
    )
endif()
