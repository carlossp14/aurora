# OpenXR presentation (lib/xr): the game's frame goes to a virtual screen in
# the headset. Linux uses the system OpenXR loader (e.g. Monado for desktop
# testing, enabled at runtime with AURORA_XR=1). Android fetches Khronos'
# loader AAR, links it, stages libopenxr_loader.so next to the build output
# for packaging. XR stays off unless AURORA_XR=1; melee-pc's immersive
# activity sets it (platforms/android/.../MeleeXrActivity.java).
include("${CMAKE_CURRENT_LIST_DIR}/AuroraDependencyVersions.cmake")

target_sources(aurora_core PRIVATE lib/xr/xr.cpp)
target_compile_definitions(aurora_core PUBLIC AURORA_ENABLE_OPENXR)

# Roomtone: the room capture's light estimation (github.com/rhythmerc/roomtone).
# ROOMTONE_SOURCE_DIR builds a local checkout instead.
if (NOT TARGET roomtone)
  set(ROOMTONE_SOURCE_DIR "" CACHE PATH "A local Roomtone checkout (empty: fetch the pinned one)")
  if (ROOMTONE_SOURCE_DIR)
    add_subdirectory("${ROOMTONE_SOURCE_DIR}" "${CMAKE_BINARY_DIR}/_deps/roomtone-build" EXCLUDE_FROM_ALL)
  else ()
    include(FetchContent)
    FetchContent_Declare(roomtone
      GIT_REPOSITORY https://github.com/rhythmerc/roomtone.git
      GIT_TAG ${AURORA_ROOMTONE_COMMIT}
      EXCLUDE_FROM_ALL
    )
    FetchContent_MakeAvailable(roomtone)
  endif ()
endif ()
target_link_libraries(aurora_core PRIVATE roomtone)

if (ANDROID)
  set(_xr_dir "${CMAKE_BINARY_DIR}/_deps/openxr_loader_android-${AURORA_OPENXR_ANDROID_VERSION}")
  set(_xr_aar "${_xr_dir}.aar")
  if (NOT EXISTS "${_xr_dir}/prefab")
    set(_xr_path "org/khronos/openxr/openxr_loader_for_android/${AURORA_OPENXR_ANDROID_VERSION}/openxr_loader_for_android-${AURORA_OPENXR_ANDROID_VERSION}.aar")
    set(_xr_ok FALSE)
    # A copy fetched beforehand (CI caches one): AURORA_OPENXR_ANDROID_AAR.
    set(_xr_local "$ENV{AURORA_OPENXR_ANDROID_AAR}")
    if (_xr_local AND EXISTS "${_xr_local}")
      file(SHA256 "${_xr_local}" _xr_sum)
      if (_xr_sum STREQUAL AURORA_OPENXR_ANDROID_SHA256)
        message(STATUS "aurora: OpenXR loader ${AURORA_OPENXR_ANDROID_VERSION} from ${_xr_local}")
        get_filename_component(_xr_parent "${_xr_aar}" DIRECTORY)
        file(MAKE_DIRECTORY "${_xr_parent}")
        file(COPY_FILE "${_xr_local}" "${_xr_aar}")
        set(_xr_ok TRUE)
      else ()
        message(WARNING "aurora: ${_xr_local} has the wrong SHA-256; downloading instead")
      endif ()
    endif ()
    # Maven Central now and then refuses a CI runner with an HTTP error: a
    # few tries on two mirrors. No EXPECTED_HASH on the download itself,
    # because CMake reports a failed hashed download as an error even when a
    # later try succeeds; the hash is checked after.
    if (NOT _xr_ok)
      message(STATUS "aurora: fetching OpenXR loader ${AURORA_OPENXR_ANDROID_VERSION} for Android")
      foreach (_xr_try RANGE 1 4)
        foreach (_xr_host "https://repo1.maven.org/maven2" "https://repo.maven.apache.org/maven2")
          file(DOWNLOAD "${_xr_host}/${_xr_path}" "${_xr_aar}" STATUS _xr_status)
          list(GET _xr_status 0 _xr_code)
          if (_xr_code EQUAL 0)
            file(SHA256 "${_xr_aar}" _xr_sum)
            if (_xr_sum STREQUAL AURORA_OPENXR_ANDROID_SHA256)
              set(_xr_ok TRUE)
              break ()
            endif ()
            set(_xr_status "wrong SHA-256 ${_xr_sum}")
          endif ()
          message(STATUS "aurora: OpenXR loader try ${_xr_try} from ${_xr_host} failed (${_xr_status})")
        endforeach ()
        if (_xr_ok)
          break ()
        endif ()
        execute_process(COMMAND "${CMAKE_COMMAND}" -E sleep 15)
      endforeach ()
    endif ()
    if (NOT _xr_ok)
      file(REMOVE "${_xr_aar}")
      message(FATAL_ERROR "aurora: could not get the OpenXR loader (${_xr_path}): ${_xr_status}")
    endif ()
    file(ARCHIVE_EXTRACT INPUT "${_xr_aar}" DESTINATION "${_xr_dir}")
  endif ()
  set(_xr_so "${_xr_dir}/prefab/modules/openxr_loader/libs/android.${ANDROID_ABI}/libopenxr_loader.so")
  add_library(aurora_openxr_loader SHARED IMPORTED)
  set_target_properties(aurora_openxr_loader PROPERTIES
          IMPORTED_LOCATION "${_xr_so}"
          IMPORTED_NO_SONAME TRUE
          INTERFACE_INCLUDE_DIRECTORIES "${_xr_dir}/prefab/modules/headers/include")
  # tools/build_android.sh copies it into jniLibs beside libmelee.so.
  configure_file("${_xr_so}" "${CMAKE_BINARY_DIR}/libopenxr_loader.so" COPYONLY)
  target_link_libraries(aurora_core PRIVATE aurora_openxr_loader vulkan nativewindow android)
else ()
  find_package(OpenXR REQUIRED CONFIG)
  find_package(Vulkan REQUIRED)
  target_link_libraries(aurora_core PRIVATE OpenXR::openxr_loader Vulkan::Vulkan)
endif ()
