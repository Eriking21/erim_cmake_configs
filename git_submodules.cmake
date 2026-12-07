# ==============================================================================
# ErimCompany CMake Helper: Git Submodules (shallow --depth 1)
# ==============================================================================

function(erim_ensure_git_submodule)
    cmake_parse_arguments(ARG "" "URL;PATH;CHECK_FILE" "" ${ARGN})

    if(NOT ARG_URL OR NOT ARG_PATH)
        message(FATAL_ERROR "erim_ensure_git_submodule: URL e PATH sao obrigatorios.")
    endif()

    set(_full_dir "${PROJECT_SOURCE_DIR}/${ARG_PATH}")
    if(ARG_CHECK_FILE)
        set(_sentinel "${_full_dir}/${ARG_CHECK_FILE}")
    else()
        set(_sentinel "${_full_dir}/.git")
    endif()

    if(EXISTS "${_sentinel}")
        return()
    endif()

    find_package(Git QUIET)
    if(NOT GIT_FOUND OR NOT EXISTS "${PROJECT_SOURCE_DIR}/.git")
        message(FATAL_ERROR
            "[${PROJECT_NAME}] Dependencia ausente: ${ARG_PATH}\n"
            "Execute: git submodule update --init --recursive --depth 1 -- ${ARG_PATH}"
        )
    endif()

    set(_is_registered FALSE)
    if(EXISTS "${PROJECT_SOURCE_DIR}/.gitmodules")
        file(READ "${PROJECT_SOURCE_DIR}/.gitmodules" _gitmodules_content)
        string(FIND "${_gitmodules_content}" "path = ${ARG_PATH}" _pos)
        if(NOT _pos EQUAL -1)
            set(_is_registered TRUE)
        endif()
    endif()

    if(_is_registered)
        message(STATUS "[${PROJECT_NAME}] Inicializando submodulo ${ARG_PATH} (--depth 1)...")
        execute_process(
            COMMAND "${GIT_EXECUTABLE}" submodule update --init --recursive --depth 1 -- "${ARG_PATH}"
            WORKING_DIRECTORY "${PROJECT_SOURCE_DIR}"
            RESULT_VARIABLE _git_rc
        )
    else()
        message(STATUS "[${PROJECT_NAME}] Adicionando submodulo ${ARG_PATH} (${ARG_URL}, --depth 1)...")
        execute_process(
            COMMAND "${GIT_EXECUTABLE}" submodule add --depth 1 "${ARG_URL}" "${ARG_PATH}"
            WORKING_DIRECTORY "${PROJECT_SOURCE_DIR}"
            RESULT_VARIABLE _git_rc
        )
        if(_git_rc EQUAL "0")
            execute_process(
                COMMAND "${GIT_EXECUTABLE}" config -f .gitmodules "submodule.${ARG_PATH}.shallow" true
                WORKING_DIRECTORY "${PROJECT_SOURCE_DIR}"
            )
        endif()
    endif()

    if(NOT _git_rc EQUAL "0" OR NOT EXISTS "${_sentinel}")
        message(FATAL_ERROR
            "[${PROJECT_NAME}] Falha ao preparar submodulo '${ARG_PATH}' (${ARG_URL}), codigo ${_git_rc}."
        )
    endif()
endfunction()
