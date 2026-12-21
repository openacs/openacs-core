<master>
<property name="doc(title)">@title;literal@</property>
<property name="context">@context;literal@</property>

<if @version_upgrade_href@ not nil>
  <div>You may <include src="/packages/acs-admin/lib/post-action" url="@version_upgrade_href;literal@" label="upgrade to this version now">.</div>
</if>
<if @prompt_text@ not nil>
  @prompt_text;noquote@
</if>


<h3>Package Information</h3>

<blockquote>
<table>
  <tr valign="baseline"><th align="left">Package Name:</th><td>@pretty_name@</td></tr>
  <tr valign="baseline"><th align="left">Version:</th><td>@version_name@</td></tr>
  <tr valign="baseline"><th align="left">OpenACS Core:</th><td>@initial_install_p_text@</td></tr>
  <tr valign="baseline"><th align="left">Singleton:</th><td>@singleton_p_text@</td></tr>
  <tr valign="baseline"><th align="left">Implements Subsite:</th><td>@implements_subsite_p_text@</td></tr>
  <tr valign="baseline"><th align="left">Inherit Templates:</th><td>@inherit_templates_p_text@</td></tr>
  <tr valign="baseline"><th align="left">Auto-mount:</th><td>@auto_mount@</td></tr>
  <tr valign="baseline"><th align="left">Status:</th><td>@status@</td></tr>
  <tr valign="baseline"><th align="left">Data Model:</th><td>@data_model_status@</td></tr>

  <tr valign="baseline"><th align="left">Database Support:</th><td>@supported_databases@</td></tr>
  <tr valign="baseline"><th align="left">CVS:</th><td>@cvs_status@</td></tr>
  <tr valign="baseline"><th align="left"><if @nr_owners eq 1>Owner</if><else>Owners</else>:</th>
     <td>@owners_text;noquote@</td></tr>
  <tr valign="baseline"><th align="left">Package Key:</th><td>@package_key@</td></tr>
  <tr valign="baseline"><th align="left">Summary:</th><td>@summary@</td></tr>
  <tr valign="baseline"><th align="left">Description:</th><td>@description@</td></tr>
  <tr valign="baseline"><th align="left">Release Date:</th><td>@release_date@</td></tr>
  <if @attribute_text@ not nil>@attribute_text;noquote@</if>
  
  <tr valign="baseline"><th align="left">Vendor:</th><td>@vendorHTML;noquote@</td></tr>
  <tr valign="baseline"><th align="left">Package URL:</th><td><a href="@package_uri@">@package_uri@</a></td></tr>
  <tr valign="baseline"><th align="left">Version URL:</th><td><a href="@version_uri@">@version_uri@</a></td></tr>
  <tr valign="baseline"><th align="left">Distribution File:</th><td>@distributionHTML;noquote@</td></tr>
</table>
</blockquote>
  
<div class="apm-package-actions">
  <section class="apm-package-panel" aria-labelledby="apm-manage-heading">
    <h4 id="apm-manage-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="cog"></span>Manage</h4>
    <ul class="apm-package-action-list">
      <li>
        <a href="@edit_package_info_href@" aria-describedby="apm-package-edit-help"><span aria-hidden="true"><adp:icon name="edit"></span><span>Edit package information</span></a>
        <p id="apm-package-edit-help" class="apm-package-action-help"><small>Also use this form to create a new version.</small></p>
      </li>
      <li><a href="@version_files_href@"><span aria-hidden="true"><adp:icon name="list"></span><span>Files</span></a></li>
      <li><a href="@version_dependency_href@"><span aria-hidden="true"><adp:icon name="link"></span><span>Dependencies and provides</span></a></li>
      <li><a href="@version_parameters_href@"><span aria-hidden="true"><adp:icon name="cog"></span><span>Parameters</span></a></li>
      <if @sitewide_admin_href@ not nil>
        <li><a href="@sitewide_admin_href@"><span aria-hidden="true"><adp:icon name="admin"></span><span>Sitewide administration</span></a></li>
      </if>
      <li><a href="@version_callbacks_href@" title="Install, instantiate and mount callbacks"><span aria-hidden="true"><adp:icon name="list-alt"></span><span>Tcl callbacks</span></a></li>
      <li><a href="@i18_href@"><span aria-hidden="true"><adp:icon name="text"></span><span>Internationalization</span></a></li>
      <if @nr_instances;literal@ gt 0>
        <li><a href="@instances_href@"><span aria-hidden="true"><adp:icon name="folder"></span><span>Installed instances <span class="apm-package-count">@nr_instances@</span></span></a></li>
      </if>
      <else>
        <li class="apm-package-note">No installed instances.</li>
      </else>
      <if @instance_create_href@ not nil>
        <li><include src="/packages/acs-admin/lib/post-action" url="@instance_create_href;literal@" label="Create instance" title="Create an unmounted instance of this package" icon="folder-add"></li>
      </if>
    </ul>
  </section>

  <section class="apm-package-panel" aria-labelledby="apm-development-heading">
    <h4 id="apm-development-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="reload"></span>Development</h4>
    <p class="apm-package-note">Reload Tcl changes or watch package files during development.</p>
    <ul class="apm-package-action-list">
      <li><include src="/packages/acs-admin/lib/post-action" url="@reload_href;literal@" label="Reload package" title="Reload changed package files" icon="reload"></li>
      <li><include src="/packages/acs-admin/lib/post-action" url="@watch_href;literal@" label="Watch package files" title="Watch all files in this package" icon="watch"></li>
    </ul>
  </section>

  <section class="apm-package-panel" aria-labelledby="apm-files-heading">
    <h4 id="apm-files-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="file"></span>Package files</h4>
    <ul class="apm-package-action-list">
      <li><a href="@version_generate_href@"><span aria-hidden="true"><adp:icon name="file"></span><span>View specification</span></a></li>
      <if @version_write_href@ not nil>
        <li><include src="/packages/acs-admin/lib/post-action" url="@version_write_href;literal@" label="Write specification" title="Write the XML package specification to the .info file" icon="edit"></li>
      </if>
      <if @generate_tarball_href@ not nil>
        <li><include src="/packages/acs-admin/lib/post-action" url="@generate_tarball_href;literal@" label="Generate distribution archive" title="Generate a distribution file from the package filesystem" icon="download"></li>
      </if>
    </ul>
    <p class="apm-package-spec-path"><tt>packages/@package_key@/@package_key@.info</tt></p>
  </section>

  <section class="apm-package-panel apm-package-panel--caution" aria-labelledby="apm-status-heading">
    <h4 id="apm-status-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="warn"></span>Disable / uninstall</h4>
    <ul class="apm-package-action-list">
      <if @version_disable_href@ not nil>
        <li><include src="/packages/acs-admin/lib/post-action" url="@version_disable_href;literal@" label="Disable package" title="Disable this version of the package" icon="unmount"></li>
      </if>
      <if @version_enable_href@ not nil>
        <li><include src="/packages/acs-admin/lib/post-action" url="@version_enable_href;literal@" label="Enable package" title="Enable this version of the package" icon="mount"></li>
      </if>
      <if @package_delete_href@ not nil>
        <li class="apm-package-action--danger"><a href="@package_delete_href@" title="Review the package uninstallation confirmation"><span aria-hidden="true"><adp:icon name="trash"></span><span>Uninstall package…</span></a></li>
      </if>
    </ul>
    <if @package_delete_href@ not nil>
      <p class="apm-package-note">Uninstall removes the package from this system.</p>
    </if>
    <elseif @version_disable_href@ nil and @version_enable_href@ nil>
      <p class="apm-package-note">No status changes are available for this version.</p>
    </elseif>
  </section>
</div>
