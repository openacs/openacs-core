
<property name="context">{/doc/acs-core-docs/ {ACS Core Documentation}} {Upgrading an OpenACS 5.0.0 or greater installation}</property>
<property name="doc(title)">Upgrading an OpenACS 5.0.0 or greater installation</property>
<master>
<style>
div.sect2 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 16px;}
div.sect3 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 6px;}
</style>              
<include src="/packages/acs-core-docs/lib/navheader"
			leftLink="upgrade-4.6.3-to-5" leftLabel="Prev"
			title="
ChapterÂ 5.Â Upgrading"
			rightLink="upgrade-openacs-files" rightLabel="Next">
		    <div class="sect1">
<div class="titlepage"><div><div><h2 class="title" style="clear: both">
<a name="upgrade-5-0-dot"></a>Upgrading an OpenACS 5.0.0 or greater
installation</h2></div></div></div><div class="itemizedlist"><ul class="itemizedlist" style="list-style-type: disc;">
<li class="listitem">
<p>
<strong>Upgrading a stock site.Â </strong>If you have
no custom code, and your site is not in a CVS repository, upgrade
with these steps:</p><div class="orderedlist"><ol class="orderedlist" type="1">
<li class="listitem"><p>Go to <a class="ulink" href="/acs-admin/install" target="_top">/acs-admin/install/</a> and click "Upgrade Your
System" in "Install from OpenACS Repository"</p></li><li class="listitem"><p>Select all of the packages you want to upgrade and proceed</p></li><li class="listitem"><p>After upgrade is complete, restart the server as indicated.</p></li><li class="listitem"><p>If you are using locales other than en_US, go to acs-lang/admin
and "Import all Messages" to load the new translated
messages. Your local translations, if any, will take precedence
over imported translations.</p></li>
</ol></div>
</li><li class="listitem">
<p>
<strong>Upgrading a Custom or CVS site.Â </strong>If
you have custom code, and your site is in a CVS repository, upgrade
with these steps:</p><div class="orderedlist"><ol class="orderedlist" type="1">
<li class="listitem"><p>
<strong>Upgrade the filesystem for all packages in
use.Â </strong><a class="xref" href="upgrade-openacs-files" title="Upgrading the OpenACS files">the section called
&ldquo;Upgrading the OpenACS files&rdquo;</a>
</p></li><li class="listitem"><p>Go to <a class="ulink" href="/acs-admin/install" target="_top">/acs-admin/install/</a> and click "Upgrade Your
System" in "Install from local filesystem"</p></li><li class="listitem"><p>Select all of the packages you want to upgrade and proceed</p></li><li class="listitem"><p>After upgrade is complete, restart the server as indicated.</p></li><li class="listitem"><p>If you are using locales other than en_US, go to acs-lang/admin
and "Import all Messages" to load the new translated
messages. Your local translations, if any, will take precedence
over imported translations.</p></li>
</ol></div>
</li>
</ul></div>
</div>
<include src="/packages/acs-core-docs/lib/navfooter"
			leftLink="upgrade-4.6.3-to-5" leftLabel="Prev" leftTitle="Upgrading OpenACS 4.6.3 to 5.0"
			rightLink="upgrade-openacs-files" rightLabel="Next" rightTitle="Upgrading the OpenACS files"
			homeLink="index" homeLabel="Home" 
			upLink="upgrade" upLabel="Up"> 
		    <a name="comments"></a>
