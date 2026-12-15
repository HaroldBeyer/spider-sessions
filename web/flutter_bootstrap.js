{{flutter_js}}
{{flutter_build_config}}
_flutter.buildConfig.builds.forEach(build => {
  if (build.mainJsPath) build.mainJsPath += '?v=51';
});
_flutter.loader.load();
