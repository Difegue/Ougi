# Ougi

Default plugin registry for [LANraragi](https://github.com/Difegue/LANraragi).  
If you want to fetch metadata from a random txt/json/yaml format, you can probably find a plugin for it here.  

This registry is parametered by default on all LANraragi installs, so if you want to install plugins from here, you can do so directly from your LRR instance by following the [Documentation.](http://placeholder.com)  

## Contributing a new plugin

Fork this repository and create your plugin in a new directory under `artifacts`.  
Make sure to mention the type of your plugin in the directory, e.g `artifacts/metadata-example-info-txt/0.0.1/Plugin.pm`.

You can test your plugin by then adding your Git fork as an [additional registry](https://sugoi.gitbook.io/lanraragi/advanced-usage/plugin-registries) on your LANraragi instance.  
Once you're done with development, just open a PR to get it reviewed/added!  

If your plugin has unit tests, you can put the matching .t files in `tests/[plugin-name]`.  
For example, `tests/metadata-example-info-txt/Plugin.t`.  
This repository only contains one set of tests per plugin, so older versions are untested by CI and only kept for reference.

Any additional files (mocks, sample files, etc) should be in the same directory as the test.  
If a matching `tests/[plugin-name]` directory exists, a CI workflow will automatically run those tests against a LANraragi Docker image on every push to your PR.  

## Contributing an update to an existing plugin  

Just make a PR directly modifying the existing plugin.  
Make sure to bump the version, but **do not** create a new subfolder/move the plugin. This allows us to review the actual plugin diff more easily.  

Update the tests if present, no PR will be approved with breaking tests.  

## What happens after a maintainer approves your PR

GitHub Actions can't push commits onto a PR from a fork, so approving a PR will immediately squash-merge it into `main`.  
Right after that merge, a bot commit (authored by `Ougi-san`) is pushed straight to `main` that:

- moves any plugin you edited in place into a new `artifacts/[plugin-name]/[new-version]/` subdirectory, restoring the untouched original at its old path, and
- regenerates `registry.json`.

You don't need to do either of these yourself -- just bump the version in your plugin as described above and the rest is automatic.  
