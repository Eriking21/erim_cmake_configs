# ==============================================================================
# ErimCompany CMake Helper: Convention-Based Build Targets (erim_set_build_targets)
# ==============================================================================
# Escaneia recursivamente <root_dir> (default: "srcs") e gera automaticamente
# targets com o nome da pasta (ou `${PROJECT_NAME}` se na raiz de <root_dir>):
#   - main(.win|.unix)?.cpp          -> add_executable(<nome>)
#   - shared(.win|.unix)?.cpp        -> add_library(<nome> SHARED)
#   - static(.win|.unix)?.cpp / lib  -> add_library(<nome> STATIC)
#   - object(.win|.unix)?.cpp        -> add_library(<nome> OBJECT)
#
# Regras:
#   - Filtra automaticamente arquivos .win. / .unix. via platform.cmake.
#   - FATAL_ERROR se uma pasta tiver mais de 1 entry point (apos filtro de SO).
#   - Targets aninhados sao suportados: arquivos de um sub-target sao excluidos
#     automaticamente do target pai (pastas comuns sem entry point pertencem ao pai).
#   - 3a passagem para `<pasta>/config.cmake` (recebe `erim_target_name`),
#     permitindo linkar qualquer target irmao/filho sem depender de ordem alfabetica.
#   - Exporta lista `ERIM_BUILD_TARGETS` no escopo chamador.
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

    file(GLOB_RECURSE _all_files CONFIGURE_DEPENDS
        LIST_DIRECTORIES FALSE
        RELATIVE "${_root_abs}"
        "${_root_abs}/*")

    list(FILTER _all_files INCLUDE REGEX "\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
    list(FILTER _all_files EXCLUDE REGEX "(^|/)\\.[^/]+/")
    erim_filter_platform_sources(_all_files)

    if(NOT _all_files)
        set(ERIM_BUILD_TARGETS "" PARENT_SCOPE)
        return()
    endif()

    # 1a passagem: descobrir recursivamente todas as pastas com entry point (incluindo raiz ".")
    set(_target_dirs "")
    foreach(_rel_file ${_all_files})
        get_filename_component(_rel_dir "${_rel_file}" DIRECTORY)
        if(_rel_dir STREQUAL "")
            set(_rel_dir ".")
        endif()

        get_filename_component(_fname "${_rel_file}" NAME)
        set(_kind "")
        if(_fname MATCHES "^main(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
            set(_kind "EXECUTABLE")
        elseif(_fname MATCHES "^shared(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
            set(_kind "SHARED")
        elseif(_fname MATCHES "^(static|lib)(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
            set(_kind "STATIC")
        elseif(_fname MATCHES "^object(\\.(win|unix))?\\.(c|C|cpp|CPP|cc|CC|cxx|CXX|c\\+\\+)$")
            set(_kind "OBJECT")
        endif()

        if(NOT _kind)
            continue()
        endif()

        if(_rel_dir STREQUAL ".")
            set(_dir_id "__ERIM_ROOT__")
            set(_disp_dir "${_root_rel}")
        else()
            string(MAKE_C_IDENTIFIER "${_rel_dir}" _dir_id)
            set(_disp_dir "${_root_rel}/${_rel_dir}")
        endif()

        if(DEFINED "_erim_dir_kind_${_dir_id}")
            message(FATAL_ERROR
                "[erim_set_build_targets] Pasta '${_disp_dir}' possui multiplos entry points: "
                "'${_erim_dir_entry_${_dir_id}}' e '${_fname}'."
            )
        endif()

        set("_erim_dir_kind_${_dir_id}" "${_kind}")
        set("_erim_dir_entry_${_dir_id}" "${_fname}")
        list(APPEND _target_dirs "${_rel_dir}")
    endforeach()

    # 2a passagem: coletar srcs exclusivos de cada target (excluindo sub-targets) e criar targets
    set(_created_targets "")
    foreach(_rel_dir ${_target_dirs})
        if(_rel_dir STREQUAL ".")
            set(_dir_id "__ERIM_ROOT__")
            set(_disp_dir "${_root_rel}")
            set(_folder_name "${PROJECT_NAME}")
            set(_cfg_path "${_root_abs}/config.cmake")
        else()
            string(MAKE_C_IDENTIFIER "${_rel_dir}" _dir_id)
            set(_disp_dir "${_root_rel}/${_rel_dir}")
            get_filename_component(_folder_name "${_rel_dir}" NAME)
            set(_cfg_path "${_root_abs}/${_rel_dir}/config.cmake")
        endif()

        set(_kind "${_erim_dir_kind_${_dir_id}}")
        string(REPLACE " " "_" _target_name "${_folder_name}")

        if(_target_name IN_LIST _created_targets)
            message(FATAL_ERROR
                "[erim_set_build_targets] Nome de target duplicado '${_target_name}' "
                "(conflito em '${_disp_dir}')."
            )
        endif()
        if(TARGET "${_target_name}")
            continue()
        endif()

        # Sub-targets aninhados dentro desta pasta
        set(_nested_dirs "")
        foreach(_other_dir ${_target_dirs})
            if(_other_dir STREQUAL _rel_dir OR _other_dir STREQUAL ".")
                continue()
            endif()
            if(_rel_dir STREQUAL ".")
                list(APPEND _nested_dirs "${_other_dir}")
            else()
                string(FIND "${_other_dir}" "${_rel_dir}/" _pos)
                if(_pos EQUAL 0)
                    list(APPEND _nested_dirs "${_other_dir}")
                endif()
            endif()
        endforeach()

        set(_target_srcs "")
        foreach(_rel_file ${_all_files})
            if(NOT _rel_dir STREQUAL ".")
                string(FIND "${_rel_file}" "${_rel_dir}/" _pos)
                if(NOT _pos EQUAL 0)
                    continue()
                endif()
            endif()

            set(_in_nested FALSE)
            foreach(_nested ${_nested_dirs})
                string(FIND "${_rel_file}" "${_nested}/" _npos)
                if(_npos EQUAL 0)
                    set(_in_nested TRUE)
                    break()
                endif()
            endforeach()

            if(NOT _in_nested)
                list(APPEND _target_srcs "${_root_abs}/${_rel_file}")
            endif()
        endforeach()

        if(_kind STREQUAL "EXECUTABLE")
            add_executable("${_target_name}" ${_target_srcs})
            message(STATUS "[erim_set_build_targets] EXECUTABLE: ${_target_name} (${_disp_dir})")
        else()
            add_library("${_target_name}" ${_kind} ${_target_srcs})
            message(STATUS "[erim_set_build_targets] ${_kind} LIB: ${_target_name} (${_disp_dir})")
        endif()

        if(EXISTS "${_cfg_path}")
            set("_erim_target_config_${_target_name}" "${_cfg_path}")
        endif()

        list(APPEND _created_targets "${_target_name}")
    endforeach()

    # 3a passagem: incluir config.cmake apos todos os targets existirem
    foreach(_target_name ${_created_targets})
        if(DEFINED "_erim_target_config_${_target_name}")
            set(erim_target_name "${_target_name}")
            include("${_erim_target_config_${_target_name}}")
        endif()
    endforeach()

    set(ERIM_BUILD_TARGETS "${_created_targets}" PARENT_SCOPE)
endfunction()
