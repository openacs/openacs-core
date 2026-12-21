<master>
<property name="doc(title)">@title;literal@</property>

<h1>@title;noquote@</h1>
<div class="apm-package-actions">
  <section class="apm-package-panel" aria-labelledby="subsite-manage-heading">
    <h4 id="subsite-manage-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="admin"></span>#acs-subsite.Administration#</h4>
    <ul class="apm-package-action-list">
  <li><a href="applications/"><span aria-hidden="true"><adp:icon name="boxes" title="Manage mounted packages"></span><span>#acs-subsite.Applications#</span></a></li>
  <li><a href="configure"><span aria-hidden="true"><adp:icon name="admin" title="Modify subsite settings"></span><span>#acs-subsite.Configure#</span></a></li>
  <li><a href="themes"><span aria-hidden="true"><adp:icon name="palette"></span><span>#acs-subsite.Themes#</span></a></li>
  <li><a href="permissions"><span aria-hidden="true"><adp:icon name="permissions" title="#acs-subsite.permissions#"></span><span>#acs-subsite.Permissions#</span></a></li>
  <li><a href="../members/"><span aria-hidden="true"><adp:icon name="user" title="Manage subsite members"></span><span>#acs-subsite.Members#</span></a></li>
  <li><a href="../shared/parameters?return_url=../admin"><span aria-hidden="true"><adp:icon name="cog" title="#acs-admin.Parameters#"></span><span>#acs-subsite.Parameters#</span></a></li>
  <li><a href="subsite-add"><span aria-hidden="true"><adp:icon name="add-new-item" title="Create a new subsite"></span><span>#acs-subsite.Create_new_subsite#</span></a></li>
  <if @convert_subsite_p;literal@ true>
    <li><a href="subsite-convert-type"><span aria-hidden="true"><adp:icon name="reload"></span><span>#acs-subsite.Convert_to_descendent_subsite_type#</span></a></li>
  </if>
    </ul>
  </section>
  <section class="apm-package-panel" aria-labelledby="subsite-advanced-heading">
    <h4 id="subsite-advanced-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="cog"></span>#acs-subsite.Advanced_Features#</h4>
    <ul class="apm-package-action-list">
  <li><a href="site-map/"><span aria-hidden="true"><adp:icon name="sitemap" title="Manage sitemap"></span><span>#acs-subsite.Site_Map#</span></a></li>
  <li><a href="groups/"><span aria-hidden="true"><adp:icon name="user"></span><span>#acs-subsite.Groups#</span></a></li>
  <li><a href="group-types/"><span aria-hidden="true"><adp:icon name="user"></span><span>#acs-subsite.Group_Types#</span></a></li>
  <li><a href="rel-segments/"><span aria-hidden="true"><adp:icon name="link"></span><span>#acs-subsite.Relational_Segments#</span></a></li>
  <li><a href="rel-types/"><span aria-hidden="true"><adp:icon name="link"></span><span>#acs-subsite.Relationship_Types#</span></a></li>
  <li><a href="object-types/"><span aria-hidden="true"><adp:icon name="list"></span><span>#acs-subsite.Object_Types#</span></a></li>
    </ul>
  </section>
  <if @sw_admin_p;literal@ true>
  <section class="apm-package-panel" aria-labelledby="subsite-sitewide-heading">
    <h4 id="subsite-sitewide-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="admin"></span>#acs-subsite.lt_For_Site-Wide_Adminis#</h4>
    <ul class="apm-package-action-list">
      <li><a href="@full_acs_admin_url@"><span aria-hidden="true"><adp:icon name="admin"></span><span>@acs_admin_name@</span></a></li>
    </ul>
  </section>
  </if>
</div>
