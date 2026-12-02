cmake_minimum_required(VERSION 3.28)

project(anmacgamer
    VERSION 2.2.1
    DESCRIPTION "Android screen mirroring, input mapping and automation"
    HOMEPAGE_URL "https://github.com/wyb-070110/anmacgamer"
    LANGUAGES C CXX
)

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Windows")
    message(STATUS "Non-Windows build: the macOS port")
endif()
if(APPLE)
    enable_language(OBJC OBJCXX)
endif()

list(APPEND CMAKE_MODULE_PATH "${PROJECT_SOURCE_DIR}/cmake")

option(GS_BUILD_APP "Build the Qt Quick application (requires Qt 6.10)" ON)
option(GS_BUILD_TESTS "Build the unit tests" ON)
# Sparkle, the framework anmacgamer.app updates itself with (tools/fetch_sparkle.sh; src/app/CMakeLists.txt).
set(GS_SPARKLE_DIR "${PROJECT_SOURCE_DIR}/deps/macos/Sparkle" CACHE PATH "Folder holding Sparkle.framework")

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_CXX_SCAN_FOR_MODULES OFF)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/bin")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/lib")
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/lib")

include(GsCompilerPolicy)

if(GS_BUILD_TESTS)
    enable_testing()
endif()

if(GS_BUILD_APP)
    set(QT_NO_PRIVATE_MODULE_WARNING ON)
    find_package(Qt6 6.10 REQUIRED COMPONENTS Core Gui Network Qml Quick QuickTemplates2 LinguistTools CorePrivate GuiPrivate
                 QuickPrivate)
    qt_standard_project_setup(REQUIRES 6.10)

    set(QT_QML_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/qml")
endif()

add_subdirectory(third_party)
add_subdirectory(src)

if(GS_BUILD_TESTS)
    add_subdirectory(tests)
endif()
