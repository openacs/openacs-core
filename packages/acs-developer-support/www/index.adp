<master>
  <property name="doc(title)">@page_title;literal@</property>
  <property name="context">@context;literal@</property>

<h1>@page_title@</h1>
<div class="apm-package-actions">
  <section class="apm-package-panel" aria-labelledby="ds-diagnostics-heading">
    <h4 id="ds-diagnostics-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="cog"></span>Diagnostics</h4>
    <ul class="apm-package-action-list">
      <multiple name="diagnostics">
        <li>
          <div class="ds-diagnostic-setting">
            <span>@diagnostics.label@</span>
            <if @diagnostics.enabled_p;literal@ true>
              <span>On · <a href="@diagnostics.toggle_url@" aria-label="Turn off @diagnostics.label@">Turn off</a></span>
            </if>
            <else>
              <span>Off · <a href="@diagnostics.toggle_url@" aria-label="Turn on @diagnostics.label@">Turn on</a></span>
            </else>
          </div>
        </li>
      </multiple>
    </ul>
  </section>

  <section class="apm-package-panel" aria-labelledby="ds-tools-heading">
    <h4 id="ds-tools-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="admin"></span>Tools and Settings</h4>
    <ul class="apm-package-action-list">
      <li><a href="shell.tcl"><span aria-hidden="true"><adp:icon name="list-alt"></span><span>OpenACS Shell</span></a></li>
      <if @nsshell_p;literal@ true>
        <li><a href="nsshell.tcl"><span aria-hidden="true"><adp:icon name="list-alt"></span><span>NaviServer Shell</span></a></li>
      </if>
      <li><a href="@parameters_url@"><span aria-hidden="true"><adp:icon name="cog"></span><span>Developer Support settings</span></a></li>
    </ul>
  </section>

  <section class="apm-package-panel" aria-labelledby="ds-collection-heading">
    <h4 id="ds-collection-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="permissions"></span>Request Data Collection</h4>
    <dl class="ds-collection-settings">
      <dt>IP address patterns</dt>
      <dd>
        <if @enabled_ips@ nil>None</if>
        <else>
          <list name="enabled_ips"><code>@enabled_ips:item@</code> </list>
        </else>
      </dd>
      <dt>Cleanup interval</dt><dd>@sweep_interval@ seconds</dd>
      <dt>Data retention</dt><dd>@data_lifetime@ seconds</dd>
    </dl>
    <if @includes_this_ip_p;literal@ false>
      <p class="apm-package-note">Your IP address (<code>@peeraddr@</code>) does not match the list. Update <code>EnabledIPs</code> in Developer Support settings if needed.</p>
    </if>
  </section>

  <if @core_docs_url@ not nil>
    <section class="apm-package-panel" aria-labelledby="developer-reference-heading">
      <h4 id="developer-reference-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="file"></span>Developer Reference</h4>
      <ul class="apm-package-action-list">
        <li><a href="@core_docs_url@acs-templating/introduction.html"><span aria-hidden="true"><adp:icon name="file"></span><span>Templating introduction</span></a></li>
        <li><a href="@core_docs_url@acs-templating/tagref/"><span aria-hidden="true"><adp:icon name="list"></span><span>ADP tag reference</span></a></li>
        <li><a href="@core_docs_url@eng-standards-versioning"><span aria-hidden="true"><adp:icon name="file"></span><span>Package version numbering and upgrade scripts</span></a></li>
        <li><a href="@core_docs_url@cvs-guidelines"><span aria-hidden="true"><adp:icon name="file"></span><span>CVS guidelines and tagging</span></a></li>
        <li><a href="@core_docs_url@releasing-package"><span aria-hidden="true"><adp:icon name="file"></span><span>Releasing an OpenACS package</span></a></li>
        <li><a href="@core_docs_url@acs-package-dev"><span aria-hidden="true"><adp:icon name="file"></span><span>Package developer manual</span></a></li>
      </ul>
    </section>
  </if>
</div>

<section class="apm-package-panel ds-recent-requests" aria-labelledby="ds-requests-heading">
  <h4 id="ds-requests-heading"><span class="apm-package-heading-icon" aria-hidden="true"><adp:icon name="list"></span>Recent Requests</h4>
  <if @recent_requests:rowcount;literal@ eq 0>
    <p class="apm-package-note">There is no request information available.</p>
  </if>
  <else>
    <div class="ds-request-table">
      <table class="table table-striped">
        <thead>
          <tr><th scope="col">Time</th><th scope="col">Duration</th><th scope="col">IP address</th><th scope="col">Request</th></tr>
        </thead>
        <tbody>
          <multiple name="recent_requests">
            <tr>
              <td>@recent_requests.start@</td>
              <td>@recent_requests.duration@</td>
              <td>@recent_requests.peeraddr@</td>
              <td>
                <a href="@recent_requests.details_url@">@recent_requests.description@</a>
                <if @recent_requests.error_url@ not nil><a href="@recent_requests.error_url@" class="text-danger">Errors</a></if>
              </td>
            </tr>
          </multiple>
        </tbody>
      </table>
    </div>
    <if @show_more;literal@ gt 0>
      <p><a href="index?request_limit=0">Show @show_more@ more requests</a></p>
    </if>
  </else>
</section>
