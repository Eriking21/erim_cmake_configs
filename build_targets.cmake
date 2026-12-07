# ==============================================================================
# ErimCompany CMake Helper: Convention-Based Build Targets (erim_set_build_targets)
# ==============================================================================
# Escaneia subpastas de <root_dir> (default: "srcs") e gera automaticamente o
# target com o nome da pasta conforme o arquivo de entrada no topo da pasta:
#   - main(.win|.unix)?.cpp          -> add_executable(<pasta>)
#   - shared(.win|.unix)?.cpp        -> add_library(<pasta> SHARED)
#   - static(.win|.unix)?.cpp / lib  -> add_library(<pasta> STATIC)
#   - object(.win|.unix)?.cpp        -> add_library(<pasta> OBJECT)
#
# Filtra automaticamente arquivos .win. / .unix. via platform.cmake.
# Hook opcional: <pasta>/config.cmake (recebe `erim_target_name`).
# Exporta lista `ERIM_BUILD_TARGETS` no escopo chamador.
# ==============================================================================

include_guard(GLOBAL)
include("${CMAKE_CURRENT_LIST_DIR}/platform.cmake")

function(erim_set_build_targets)
    if(ARGC GREATER 0)
        set(_root_rel "${ARGV0}")
    else()
        set(_root_rel "srcs")
    endif()

    if(IS_ABSOLUTE "${_root_rel}")
        set(_root_abs "${_root_rel}")
    else()
        set(_root_abs "${PROJECT_SOURCE_DIR}/${_root_rel}")
    endif()

    if(NOT EXISTS "${_root_abs}")
        set(ERIM_BUILD_TARGETS "" PARENT_SCOPE)
        return()
    endif()

    file(GLOB _folders CONFIGURE_DEPENDS LIST_DIRECTORIES TRUE "${_root_abs}/*")
    set(_created_targets "")

    foreach(_folder ${_folders})
        if(NOT IS_DIRECTORY "${_folder}")
            continue()
        endif()

        get_filename_component(_folder_name "${_folder}" NAME)
        if(_folder_name MATCHES "^\\.")
            continue()
        endif()
        string(REPLACE " " "_" _target_name "${_folder_name}")

        if(TARGET "${_target_name}")
            continue()
        endif()

        file(GLOB_RECURSE _target_srcs CONFIGURE_DEPENDS
            LIST_DIRECTORIES FALSE
            "${_folder}/*")
        list(FILTER _target_srcs INCLUDE REGEX "\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
        erim_filter_platform_sources(_target_srcs)

        if(NOT _target_srcs)
            continue()
        endif()

        set(_kind "")
        foreach(_src ${_target_srcs})
            get_filename_component(_src_dir "${_src}" DIRECTORY)
            if(NOT _src_dir STREQUAL "${_folder}")
                continue()
            endif()
            get_filename_component(_fname "${_src}" NAME)

            if(_fname MATCHES "^main(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
                set(_kind "EXECUTABLE")
                break()
            elseif(_fname MATCHES "^shared(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
                set(_kind "SHARED")
                break()
            elseif(_fname MATCHES "^(static|lib)(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
                set(_kind "STATIC")
                break()
            elseif(_fname MATCHES "^object(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
                set(_kind "OBJECT")
                break()
            endif()
        endforeach()

        if(NOT _kind)
            continue()
        endif()

        if(_kind STREQUAL "EXECUTABLE")
            add_executable("${_target_name}" ${_target_srcs})
            message(STATUS "[erim_set_build_targets] EXECUTABLE: ${_target_name}")
        else()
            add_library("${_target_name}" ${_kind} ${_target_srcs})
            message(STATUS "[erim_set_build_targets] ${_kind} LIB: ${_target_name}")
        endif()

        if(EXISTS "${_folder}/config.cmake")
            set("_erim_target_config_${_target_name}" "${_folder}/config.cmake")
        endif()

        list(APPEND _created_targets "${_target_name}")
    endforeach()

    # 2a passagem: incluir config.cmake apos todos os targets existirem
    foreach(_target_name ${_created_targets})
        if(DEFINED "_erim_target_config_${_target_name}")
            set(erim_target_name "${_target_name}")
            include("${_erim_target_config_${_target_name}}")
        endif()
    endforeach()

    set(ERIM_BUILD_TARGETS "${_created_targets}" PARENT_SCOPE)
endfunction()
