{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
  onEntrypointLoaded: async function (engineInitializer) {
    const loading = document.getElementById('app-loading');
    try {
      const appRunner = await engineInitializer.initializeEngine();
      await appRunner.runApp();
    } catch (error) {
      console.error('Flutter failed to start:', error);
      if (loading) {
        loading.classList.remove('hidden');
        loading.innerHTML =
          '<div class="boot-panel">' +
          '<h1>Smart Stock Manager</h1>' +
          '<p>Web startup failed. Run the Windows app instead:</p>' +
          '<code>flutter run -d windows</code>' +
          '</div>';
      }
      return;
    }
    loading?.classList.add('hidden');
  },
});
