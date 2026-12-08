#
# Provide always the interface to the (docker) container mapping,
# needed e.g. by util_current_location.
#
::acs::Container create ::acs::container {
    #
    # Shared interface to the container's internal-to-external network mapping.
    # The mapping is loaded from /scripts/docker-dict.tcl when available.
    # Use "acs::container active_p" to check whether a mapping was loaded,
    # and "acs::container mapping" to retrieve it (empty when unavailable).
    # Mapping keys are internal ports such as "8080/tcp"; each value is a
    # dict containing the external host, port and proto.
    #
}

#
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
