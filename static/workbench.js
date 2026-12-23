// Lazy-load only requested project; normal form posts retain server-side CSRF and authorization.
for (const panel of document.querySelectorAll('details[data-project]')) {
  panel.addEventListener('toggle', async () => {
    if (!panel.open || panel.dataset.loaded) return;
    const body = panel.querySelector('.project-body');
    panel.dataset.loaded = 'loading';
    try {
      const r = await fetch('/project/' + encodeURIComponent(panel.dataset.project) + '?fragment=1', {credentials:'same-origin'});
      if (!r.ok) throw new Error('请求失败');
      body.innerHTML = await r.text();
      panel.dataset.loaded = 'yes';
      const params = new URLSearchParams(location.search);
      if (params.get('open') === panel.dataset.project) {
        const group = document.getElementById('project-' + panel.dataset.project + '-g' + params.get('group'));
        if (group) group.open = true;
      }
    } catch (_) {
      delete panel.dataset.loaded;
      body.textContent = '暂时无法加载。请折叠后重新展开，或使用独立详情页。';
      const link = document.createElement('a'); link.href = '/project/' + panel.dataset.project; link.textContent = ' 打开详情页'; body.append(link);
    }
  });
}

const openId = new URLSearchParams(location.search).get('open');
if (openId) for (const panel of document.querySelectorAll('details[data-project]')) if (panel.dataset.project === openId) panel.open = true;

// Prevent accidental repeated submits on a single page; do not disable the clicked
// submitter (its name/value distinguishes "save draft" from "submit").
document.addEventListener('submit', (event) => {
  const form = event.target;
  if (form.dataset.submitting === '1') { event.preventDefault(); return; }
  form.dataset.submitting = '1';
  form.setAttribute('aria-busy', 'true');
});
window.addEventListener('pageshow', () => {
  for (const form of document.querySelectorAll('form[data-submitting]')) {
    delete form.dataset.submitting;
    form.removeAttribute('aria-busy');
  }
});
