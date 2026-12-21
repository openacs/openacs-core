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
  
<ul class="action-links">
<li><a href="@edit_package_info_href@">Edit above information</a> (Also use this to create a new version)</li>
</ul>

<h4>Manage</h4>

<ul class="action-links">
  <li><a href="@version_files_href@">Files</a></li>
  <li><a href="@version_dependency_href@">Dependencies and Provides</a></li>
  <li><a href="@version_parameters_href@">Parameters <adp:icon name="cog"></a></li>
  <if @sitewide_admin_href@ not nil><li><a href="@sitewide_admin_href@">Sitewide Admin <adp:icon name="admin"></a></li></if>
  <li><a href="@version_callbacks_href@">Tcl Callbacks (install, instantiate, mount)</a></li>
  <li><a href="@i18_href@">Internationalization</a></li>
  <li>@instancesHTML;noquote@</li>
  @instance_createHTML;noquote@
</ul>

<h4>Update Blueprint</h4>

<ul class="action-links">
  <li><include src="/packages/acs-admin/lib/post-action" url="@reload_href;literal@" label="Reload this package" icon="reload" icon_position="after"></li>
  <li><include src="/packages/acs-admin/lib/post-action" url="@watch_href;literal@" label="Watch all files in package" icon="watch" icon_position="after"></li>
</ul>

<h4>XML .info package specification file</h4>

<ul class="action-links">
  <li><a href="@version_generate_href@">Display an XML package specification file for this version</a></li>
  <if @version_write_href@ not nil><li><include src="/packages/acs-admin/lib/post-action" url="@version_write_href;literal@" label="Write an XML package specification to the packages/@package_key;literal@/@package_key;literal@.info file" label_parts="@version_write_label_parts;literal@"></li>
  </if>
  <if @generate_tarball_href@ not nil><li><include src="/packages/acs-admin/lib/post-action" url="@generate_tarball_href;literal@" label="Generate a distribution file for this package from the filesystem"></li>
  </if>
</ul>

<h4>Disable/Uninstall</h4>

<ul class="action-links">
  <if @version_disable_href@ not nil><li><include src="/packages/acs-admin/lib/post-action" url="@version_disable_href;literal@" label="Disable this version of the package"></li>
  </if>
  <if @version_enable_href@ not nil><li><include src="/packages/acs-admin/lib/post-action" url="@version_enable_href;literal@" label="Enable this version of the package"></li>
  </if>
  <if @package_delete_href@ not nil><li><a href="@package_delete_href@">Uninstall
        this package from your system</a> (be very careful!)</li>
  </if>
</ul>
           

