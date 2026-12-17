idf_component_register(
    SRCS "app_main.c" "app_ao.c"
    INCLUDE_DIRS "."
    REQUIRES kode
    PRIV_REQUIRES kscreen
)
