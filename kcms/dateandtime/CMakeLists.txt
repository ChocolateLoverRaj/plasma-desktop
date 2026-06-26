# KI18N Translation Domain for this library
add_definitions(-DTRANSLATION_DOMAIN=\"kcmkclock\")

kcmutils_add_qml_kcm(kcm_clock
    SOURCES
        dateandtime.cpp
        dateandtime.h
        message.h
)

qt_add_dbus_interface(kcm_clock_DBUS_SRCS ${CMAKE_CURRENT_SOURCE_DIR}/timedated1.xml timedated_interface)
target_sources(kcm_clock PRIVATE ${kcm_clock_DBUS_SRCS})

target_link_libraries(kcm_clock PRIVATE
    Qt::DBus
    Qt::Quick
    KF6::CoreAddons
    KF6::KCMUtils
    KF6::I18n
)
