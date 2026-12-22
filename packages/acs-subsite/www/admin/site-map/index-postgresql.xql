<?xml version="1.0"?>

<queryset>
    <rdbms><type>postgresql</type><version>7.1</version></rdbms>

    <fullquery name="dbqd.acs-subsite.www.admin.site-map.index.nodes_select">
        <rdbms><type>postgresql</type><version>8.4</version></rdbms>
        <querytext>
            with recursive ancestors as (
                select node_id, parent_id from site_nodes where node_id = :root_id
                union all
                select n.node_id, n.parent_id
                from site_nodes n join ancestors a on n.node_id = a.parent_id
            ), visible_branch as (
                select node_id from site_nodes where node_id = :root_id
                union all
                select n.node_id
                from site_nodes n join visible_branch b on n.parent_id = b.node_id
                where b.node_id in ([join $expand ", "])
                  and (n.object_id is null or acs_permission.permission_p(n.object_id, :user_id, 'read'))
            ), visible_ids as (
                select node_id, 0 as in_branch_p from ancestors where node_id != :root_id
                union all
                select node_id, 1 as in_branch_p from visible_branch
            ), site_map as (
                select n.*, v.in_branch_p, site_node__url(n.node_id) as url
                from visible_ids v join site_nodes n using (node_id)
                where n.object_id is null or acs_permission.permission_p(n.object_id, :user_id, 'read')
            )
            select p.package_id, p.package_key, pt.pretty_name as package_pretty_name,
                   apm_package_type__num_parameters(p.package_key) as parameter_count,
                   s.node_id, s.url, s.name, s.in_branch_p,
                   char_length(s.url) - char_length(replace(s.url, '/', '')) - 1 as mylevel,
                   s.object_id, s.directory_p, s.parent_id,
                   case when exists (
                       select 1 from site_nodes child where child.parent_id = s.node_id
                         and (child.object_id is null or acs_permission.permission_p(child.object_id, :user_id, 'read'))
                   ) then 1 else 0 end as n_children,
                   p.instance_name as object_name,
                   acs_permission.permission_p(s.object_id, :user_id, 'admin') as object_admin_p
            from site_map s
            left join apm_packages p on p.package_id = s.object_id
            left join apm_package_types pt on pt.package_key = p.package_key
            order by s.url
        </querytext>
    </fullquery>

    
    <fullquery name="services_select">
        <rdbms><type>postgresql</type><version>8.4</version></rdbms>
        <querytext>
            select
                ap.package_id,
                ap.package_key,
                ap.instance_name,
                apm_package_type__num_parameters(ap.package_key) as parameter_count
            from apm_packages ap
            where ap.package_id IN (
                    select orig_object_id from
                    acs_permission.permission_p_recursive_array(array(
                        select package_id
                        from   apm_packages ap,
                        apm_package_types
                        where  ap.package_key = apm_package_types.package_key
                        and    package_type = 'apm_service'
                        and    not exists (select 1 from site_nodes sn where sn.object_id = package_id)
                        order by instance_name
                    ), :user_id, 'admin')
            )
            order by instance_name
        </querytext>
    </fullquery>

</queryset>
