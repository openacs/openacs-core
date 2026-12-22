<master>
<property name="doc(title)">@page_title;literal@</property>
<property name="context">@context;literal@</property>

<p>
  Please select one of the following packages to mount on <code><strong>@site_node_url@</strong></code>.
</p>

<if @unmounted:rowcount;literal@ gt 0>
  <p>
    These package instances are not mounted anywhere else:
  </p>

  <ul>
    <multiple name="unmounted">
      <li><include src="/packages/acs-subsite/lib/admin-post-action" url="@unmounted.url;literal@" label="@unmounted.name;literal@"> (@unmounted.package_pretty_name@)
    </multiple>
  </ul>
</if>

<if @mounted:rowcount;literal@ gt 0>
  <p>
    These instances are already mounted elsewhere. Selecting one of them
    will create an additional location for the same application:
  </p>

  <ul>
    <multiple name="mounted">
      <li><include src="/packages/acs-subsite/lib/admin-post-action" url="@mounted.url;literal@" label="@mounted.name;literal@"> (@mounted.package_pretty_name@)
    </multiple>
  </ul>
</if>

<if @singleton:rowcount;literal@ gt 0>
  <p>
    These packages are centralized services and are probably not meant to
    be mounted anywhere:
  </p>

  <ul>
    <multiple name="singleton">
      <li><include src="/packages/acs-subsite/lib/admin-post-action" url="@singleton.url;literal@" label="@singleton.name;literal@"> (@singleton.package_pretty_name@)
    </multiple>
  </ul>
</if>
