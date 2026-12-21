<master>
<property name="doc(title)">Confirm privilege modification for user #@user_id;literal@</property>
<property name=context>@context;literal@</property>

Are you sure you wish to @action@ admin privileges for user
<strong>@user_info.name@</strong> (@user_info.email@, #@user_id@) ?

<p></p>

<if @action@ eq "grant">
  <include src="/packages/acs-admin/lib/post-action" url="@confirmed_url;literal@" label="Grant privileges"> |
</if>
<else>
  <include src="/packages/acs-admin/lib/post-action" url="@confirmed_url;literal@" label="Revoke privileges"> |
</else>

<a href="@return_url@">Cancel</a>
