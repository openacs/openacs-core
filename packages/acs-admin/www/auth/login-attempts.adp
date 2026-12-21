<master>
<property name="context">@context;literal@</property>
<property name="doc(title)">@page_title;literal@</property>


<h1>Login Attempts</h1>

<p>View/Administrate all consecutive failed login attempts.</p>

<listtemplate name="login_attempts"></listtemplate>


<include src="/packages/acs-admin/lib/post-action" url="login-attempts-reset?attempt_key=all" label="Flush all">
