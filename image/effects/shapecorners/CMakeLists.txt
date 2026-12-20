cmake_minimum_required(VERSION 3.16)
project(kwin4_effect_shapecorners CXX)

# The GXDE kwin fork renames KWin's headers with a deepin_ prefix and keeps the
# KWin namespace, so this is the upstream ShapeCorners effect with three include
# names changed and nothing else. It rounds every window the compositor draws,
# whatever toolkit the window belongs to.
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)

find_package(Qt5 REQUIRED COMPONENTS Core Gui Widgets DBus)
find_package(KF5 REQUIRED COMPONENTS Config ConfigWidgets CoreAddons I18n WindowSystem)

find_library(KWIN_EFFECTS_LIB NAMES kwineffects deepin-kwineffects gxde-kwineffects)
if (NOT KWIN_EFFECTS_LIB)
    message(FATAL_ERROR "no kwin effects library found")
endif ()

add_library(kwin4_effect_shapecorners MODULE shapecorners.cpp)
set_target_properties(kwin4_effect_shapecorners PROPERTIES PREFIX "")
target_include_directories(kwin4_effect_shapecorners PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(kwin4_effect_shapecorners
    Qt5::Core Qt5::Gui Qt5::Widgets Qt5::DBus
    KF5::ConfigCore KF5::ConfigGui KF5::CoreAddons KF5::I18n KF5::WindowSystem
    ${KWIN_EFFECTS_LIB})
