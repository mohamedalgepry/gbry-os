cmake_minimum_required(VERSION 3.16)
project(kwin4_effect_shapecorners CXX)

# The GXDE kwin fork renames KWin's headers with a deepin_ prefix and keeps the
# KWin namespace, so this is the upstream ShapeCorners effect with three include
# names changed and nothing else. It rounds every window the compositor draws,
# whatever toolkit the window belongs to.
#
# The KF5 pieces are found as plain libraries rather than through find_package(KF5),
# which needs the ECM module path that a bare trixie container does not set up.
set(CMAKE_CXX_STANDARD 17)
# moc runs on the header rather than through AUTOMOC: pointed at the .cpp it stopped
# at the trailing moc include with "Parse error at FILE".
set(CMAKE_AUTOMOC OFF)

find_package(Qt5 REQUIRED COMPONENTS Core Gui Widgets DBus)

set(LINK_LIBS "")
foreach(lib KF5ConfigCore KF5ConfigGui KF5CoreAddons KF5I18n KF5WindowSystem kwineffects deepin-kwineffects gxde-kwineffects)
    find_library(LIB_${lib} NAMES ${lib})
    if (LIB_${lib})
        message(STATUS "found ${lib}: ${LIB_${lib}}")
        list(APPEND LINK_LIBS ${LIB_${lib}})
    endif ()
endforeach ()

# Only the names the fork actually ships are linked: naming the missing ones turns
# them into NOTFOUND variables, which cmake refuses to link.
list(FIND LINK_LIBS "${LIB_deepin-kwineffects}" HAVE_EFFECTS)
if (HAVE_EFFECTS EQUAL -1 AND NOT LIB_kwineffects AND NOT LIB_gxde-kwineffects)
    message(FATAL_ERROR "no kwin effects library found")
endif ()

get_target_property(MOC_EXECUTABLE Qt5::moc IMPORTED_LOCATION)
if (NOT MOC_EXECUTABLE)
    find_program(MOC_EXECUTABLE moc REQUIRED)
endif ()
add_custom_command(
    OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/moc_shapecorners.cpp
    COMMAND ${MOC_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/shapecorners.h
            -o ${CMAKE_CURRENT_BINARY_DIR}/moc_shapecorners.cpp
    DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/shapecorners.h)

add_library(kwin4_effect_shapecorners MODULE shapecorners.cpp ${CMAKE_CURRENT_BINARY_DIR}/moc_shapecorners.cpp)
set_target_properties(kwin4_effect_shapecorners PROPERTIES PREFIX "")
# The fork header includes <KPluginFactory> and friends unqualified, which needs the
# KF5 include tree on the search path; the libraries alone do not carry it.
file(GLOB KF5_INCLUDE_DIRS LIST_DIRECTORIES true /usr/include/KF5/*)
target_include_directories(kwin4_effect_shapecorners PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR} /usr/include/KF5 ${KF5_INCLUDE_DIRS})
target_link_libraries(kwin4_effect_shapecorners
    Qt5::Core Qt5::Gui Qt5::Widgets Qt5::DBus
    ${LINK_LIBS})
