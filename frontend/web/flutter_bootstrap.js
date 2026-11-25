{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  // Serve the rendering engine from this computer as well as the app itself.
  config: { canvasKitBaseUrl: 'canvaskit/' },
  onEntrypointLoaded: async function (engineInitializer) {
    try {
      window.teachVisionStartup.status('Preparing TeachVision…');
      const appRunner = await engineInitializer.initializeEngine();
      window.teachVisionStartup.status('Opening TeachVision…');
      await appRunner.runApp();
      window.teachVisionStartup.complete();
    } catch (error) {
      window.teachVisionStartup.fail(error);
    }
  }
}).catch(function (error) {
  window.teachVisionStartup.fail(error);
});
