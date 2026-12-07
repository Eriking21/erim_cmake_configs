set(CXX_SCAN_FOR_MODULES ON)
set(CMAKE_CXX_SCAN_FOR_MODULES ON)
set(CMAKE_EXPERIMENTAL_CXX_MODULES ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_EXPERIMENTAL_CXX_MODULE_DYNDEP 1)
set(CMAKE_EXPERIMENTAL_CXX_MODULE_CMAKE_API "2182bf5c-ef0d-489a-91da-49dbc3090d2a")
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

include("${CMAKE_CURRENT_LIST_DIR}/git_submodules.cmake")

# ==============================================================================
# 1. CORE CXX MODULES (em cxx_modules/) - Compilados como OBJECT
# ==============================================================================
file(GLOB CORE_CXX_MODULES
    LIST_DIRECTORIES TRUE
    RELATIVE "${PROJECT_SOURCE_DIR}/cxx_modules"
    "${PROJECT_SOURCE_DIR}/cxx_modules/*")

file(GLOB_RECURSE CORE_CXX_MODULES_FILES
    LIST_DIRECTORIES FALSE
    RELATIVE "${PROJECT_SOURCE_DIR}"
    "${PROJECT_SOURCE_DIR}/cxx_modules/*")

set(VALID_CXX_MODULES "")
message("
****************************************")
message("CREATING CORE CXX MODULES (cxx_modules/) [OBJECT]")

foreach(tName ${CORE_CXX_MODULES})
    if(IS_DIRECTORY "${PROJECT_SOURCE_DIR}/cxx_modules/${tName}")
        set(pub ${CORE_CXX_MODULES_FILES})
        set(priv ${CORE_CXX_MODULES_FILES})
        set(srcs ${CORE_CXX_MODULES_FILES})
        
        list(FILTER srcs INCLUDE REGEX "^cxx_modules/${tName}/.*(.cpp|.CPP|.cc|.CC|.cxx|.CXX)$")
        list(FILTER priv INCLUDE REGEX "^cxx_modules/${tName}/.*/[^/]+(.ixx|.cppm)$")
        list(FILTER pub INCLUDE REGEX "^cxx_modules/${tName}/[^/]+(.ixx|.cppm)$")

        if(WIN32)
            list(FILTER srcs EXCLUDE REGEX "\.unix\.")
            list(FILTER priv EXCLUDE REGEX "\.unix\.")
            list(FILTER pub EXCLUDE REGEX "\.unix\.")
        else()
            list(FILTER srcs EXCLUDE REGEX "\.win\.")
            list(FILTER priv EXCLUDE REGEX "\.win\.")
            list(FILTER pub EXCLUDE REGEX "\.win\.")
        endif()

        if(pub OR priv OR srcs)
            add_library("${tName}_cxx_module" OBJECT)
            target_include_directories("${tName}_cxx_module" PRIVATE
                "${PROJECT_SOURCE_DIR}"
                "${PROJECT_SOURCE_DIR}/includes"
                "${PROJECT_SOURCE_DIR}/cxx_modules"
                "${PROJECT_SOURCE_DIR}/resources"
                "${PROJECT_SOURCE_DIR}/resources/protocols"
            )
            target_link_options("${tName}_cxx_module" PRIVATE -nostdlib++ -nostdlib)
            target_sources("${tName}_cxx_module"
                PRIVATE ${srcs}
                PUBLIC FILE_SET public_interface TYPE CXX_MODULES FILES ${pub}
                PRIVATE FILE_SET private_interface TYPE CXX_MODULES FILES ${priv}
            )
            message("# Core Module: ${tName}_cxx_module (OBJECT)")
            list(APPEND VALID_CXX_MODULES "${tName}")
        endif()
    endif()
endforeach()

# Agregador soberano de módulos
add_library(MY_CXX_MODULES INTERFACE)
foreach(tName ${VALID_CXX_MODULES})
    target_link_libraries(MY_CXX_MODULES INTERFACE ${tName}_cxx_module)
    if(EXISTS "${PROJECT_SOURCE_DIR}/cxx_modules/${tName}/config.cmake")
        set(cxx_module_name "${tName}_cxx_module")
        include("${PROJECT_SOURCE_DIR}/cxx_modules/${tName}/config.cmake")
    endif()
endforeach()

# ==============================================================================
# 2. PROTOCOLS MODULES & EXECUTABLES (em resources/protocols/)
# ==============================================================================
if(EXISTS "${PROJECT_SOURCE_DIR}/resources/protocols/CMakeLists.txt")
    include("${PROJECT_SOURCE_DIR}/resources/protocols/CMakeLists.txt")
endif()

# Aliases de compatibilidade histórica
if(TARGET protocol_roles_manager_cxx_module AND NOT TARGET protocol_role_cxx_module)
    add_library(protocol_role_cxx_module ALIAS protocol_roles_manager_cxx_module)
endif()
if(TARGET protocol_tickets_pool_cxx_module AND NOT TARGET protocol_protocol_tickets_pool_cxx_module)
    add_library(protocol_protocol_tickets_pool_cxx_module ALIAS protocol_tickets_pool_cxx_module)
endif()
