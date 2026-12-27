<div class="apm-package-actions acs-admin-service-panels">
  <section class="apm-package-panel" aria-labelledby="admin-site-heading">
    <h4 id="admin-site-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="admin"></span>Site administration</h4>
    <ul class="apm-package-action-list">
      <li><a href="@acs_admin_url@posture-overview"><span aria-hidden="true"><adp:icon name="admin"></span><span>Security and Privacy Posture Overview</span></a></li>
      <li><a href="@acs_admin_url@users"><span aria-hidden="true"><adp:icon name="user"></span><span>Users</span></a></li>
      <li><a href="@acs_admin_url@auth"><span aria-hidden="true"><adp:icon name="cog"></span><span>Authentication</span></a></li>
      <li><a href="@current_subsite_permissions_url@"><span aria-hidden="true"><adp:icon name="permissions"></span><span>Permissions</span></a></li>
      <li><a href="@current_subsite_admin_url@"><span aria-hidden="true"><adp:icon name="admin"></span><span>Current subsite administration</span></a></li>
      <li><a href="subsites"><span aria-hidden="true"><adp:icon name="folder"></span><span>Subsites <span class="apm-package-count">@nr_subsites@</span></span></a></li>
      <li><a href="/admin/host-node-map/"><span aria-hidden="true"><adp:icon name="link"></span><span>#acs-subsite.Host_Node_Map#</span></a></li>
      <li><a href="@acs_lang_admin_url@"><span aria-hidden="true"><adp:icon name="text"></span><span>Internationalization/Localization</span></a></li>
      <if @cluster_enabled_p@ true><li><a href="cluster"><span aria-hidden="true"><adp:icon name="folder"></span><span>Cluster Nodes</span></a></li></if>
      <li><a href="@acs_core_docs_url@"><span aria-hidden="true"><adp:icon name="file"></span><span>Documentation</span></a></li>
    </ul>
    <hr>
    <p><a class="button" href="@acs_admin_url@server-restart"><span aria-hidden="true"><adp:icon name="reload"></span> Restart server…</a></p>
    <p class="apm-package-note">Review and confirm before restarting the server.</p>
  </section>
  <div class="acs-admin-service-stack">
  <section class="apm-package-panel" aria-labelledby="admin-packages-heading">
    <h4 id="admin-packages-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="folder"></span>OpenACS Packages</h4>
    <ul class="apm-package-action-list">
      <li><a href="@acs_admin_url@apm"><span aria-hidden="true"><adp:icon name="folder"></span><span>Package Manager</span></a></li>
      <li><a href="@acs_admin_url@install/"><span aria-hidden="true"><adp:icon name="download"></span><span>Install or Upgrade Packages</span></a></li>
    </ul>
  </section>
  <section class="apm-package-panel" aria-labelledby="admin-developer-heading">
    <h4 id="admin-developer-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="cog"></span>Developer Tools</h4>
    <ul class="apm-package-action-list">
      <if @acs_api_browser_url@ not nil><li><a href="@acs_api_browser_url@"><span aria-hidden="true"><adp:icon name="list"></span><span>API Browser</span></a></li></if>
      <if @acs_developer_support_url@ not nil><li><a href="@acs_developer_support_url@"><span aria-hidden="true"><adp:icon name="cog"></span><span>Developer Support</span></a></li></if>
      <if @acs_automated_testing_url@ not nil><li><a href="@acs_automated_testing_url@admin/"><span aria-hidden="true"><adp:icon name="list-alt"></span><span>Automated Testing</span></a></li></if>
      <if @acs_service_contract_url@ not nil><li><a href="@acs_service_contract_url@"><span aria-hidden="true"><adp:icon name="link"></span><span>Service Contracts</span></a></li></if>
    </ul>
  </section>
  <section class="apm-package-panel" aria-labelledby="admin-monitoring-heading">
    <h4 id="admin-monitoring-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="list"></span>Monitoring</h4>
    <ul class="apm-package-action-list">
      <if @nsstats_url@ not nil><li><a href="@nsstats_url@"><span aria-hidden="true"><adp:icon name="list"></span><span>NaviServer Statistics</span></a></li></if>
      <if @request_monitor_url@ not nil><li><a href="@request_monitor_url@"><span aria-hidden="true"><adp:icon name="list"></span><span>XOTcl Request Monitor</span></a></li></if>
      <li><a href="@acs_admin_url@monitor"><span aria-hidden="true"><adp:icon name="list"></span><span>Active connections</span></a></li>
      <li><a href="@acs_admin_url@cache/"><span aria-hidden="true"><adp:icon name="list-alt"></span><span>Cache Info</span></a></li>
    </ul>
  </section>
  </div>
</div>
