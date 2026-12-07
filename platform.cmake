# ==============================================================================
# ErimCompany CMake Helper: Cross-Platform Source Filtering (.win. / .unix.)
# ==============================================================================

include_guard(GLOBAL)

function(erim_filter_platform_sources sources_var)
    set(filtered "${${sources_var}}")
    if(WIN32)
        list(FILTER filtered EXCLUDE REGEX "\\.unix\\.")
    else()
        list(FILTER filtered EXCLUDE REGEX "\\.win\\.")
    endif()
    set(${sources_var} "${filtered}" PARENT_SCOPE)
endfunction()
