#
# The acs::misc_cache is a successor of the util_memoize_cache, but in
# a partitioned fashion to make it scalable. It should only be used
# for situation, where no wild-card flushes are required.
#
set cacheType [expr {[::acs::icanuse "ns_hash"] ? "HashKeyPartitionedCache" : "Cache"}]
::acs::$cacheType create ::acs::misc_cache \
    -package_key acs-tcl \
    -parameter MiscCache \
    -default_size 100KB {
        #
        # Generic cache. This cache is a successor of the
        # util_memoize_cache, but in a partitioned fashion to make it
        # scalable. It should only be used for situation, where no
        # wild-card flushes are required.        
    }


#
# Disk cache partitioning is fixed for the lifetime of the server.
# Configure the count in ns_section ns/server/${server}/acs/acs-tcl:
#   ns_param DiskCachePartitions 4
#
if {![nsv_exists ad_disk_cache mutex] && ![nsv_exists ad_disk_cache mutexes]} {
    set disk_cache_default_partitions 4
    set disk_cache_partitions [::parameter::get_from_package_key \
                                   -package_key acs-tcl \
                                   -parameter DiskCachePartitions \
                                   -default $disk_cache_default_partitions]
    if {![string is integer -strict $disk_cache_partitions] || $disk_cache_partitions < 1} {
        ns_log warning "Invalid acs-tcl.DiskCachePartitions '$disk_cache_partitions', using $disk_cache_default_partitions"
        set disk_cache_partitions $disk_cache_default_partitions
    }

    set disk_cache_mutexes {}
    for {set i 0} {$i < $disk_cache_partitions} {incr i} {
        lappend disk_cache_mutexes [ns_mutex create disk_cache-$i]
    }
    nsv_set ad_disk_cache mutexes $disk_cache_mutexes
    unset disk_cache_default_partitions disk_cache_partitions disk_cache_mutexes i
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:

