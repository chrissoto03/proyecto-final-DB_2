(() => {
  const root = document.documentElement;
  const sidebar = document.getElementById('app-sidebar');
  if (!sidebar) return;
  const toggle = sidebar.querySelector('[data-sidebar-toggle]');
  const openers = document.querySelectorAll('[data-sidebar-open]');
  const closers = document.querySelectorAll('[data-sidebar-close]');
  const mobile = window.matchMedia('(max-width: 900px)');
  const setMobileOpen = open => {
    root.classList.toggle('nav-mobile-open', open);
    openers.forEach(button => button.setAttribute('aria-expanded', String(open)));
  };
  const setCollapsed = collapsed => {
    root.classList.toggle('nav-collapsed', collapsed);
    toggle.setAttribute('aria-expanded', String(!collapsed));
    toggle.setAttribute('aria-label', collapsed ? 'Expandir menú' : 'Contraer menú');
    toggle.firstElementChild.textContent = collapsed ? '›' : '‹';
    try { localStorage.setItem('rentatica-nav-collapsed', String(collapsed)); } catch { }
  };
  try { setCollapsed(localStorage.getItem('rentatica-nav-collapsed') === 'true'); } catch { }
  toggle.addEventListener('click', () => setCollapsed(!root.classList.contains('nav-collapsed')));
  openers.forEach(button => button.addEventListener('click', () => setMobileOpen(true)));
  closers.forEach(button => button.addEventListener('click', () => setMobileOpen(false)));
  document.addEventListener('keydown', event => { if (event.key === 'Escape') setMobileOpen(false); });
  sidebar.querySelectorAll('a').forEach(link => link.addEventListener('click', () => { if (mobile.matches) setMobileOpen(false); }));
  const inventory = sidebar.querySelector('.sidebar-inventory');
  const inventoryToggle = sidebar.querySelector('[data-inventory-toggle]');
  if (inventory && inventoryToggle) {
    inventoryToggle.addEventListener('click', () => {
      const open = !inventory.classList.contains('is-open');
      inventory.classList.toggle('is-open', open);
      inventoryToggle.setAttribute('aria-expanded', String(open));
      inventoryToggle.setAttribute('aria-label', open ? 'Contraer filtros de inventario' : 'Expandir filtros de inventario');
    });
  }
  const selectFromHash = () => {
    const target = location.hash.slice(1);
    if (!target) return;
    sidebar.querySelectorAll('[data-nav]').forEach(link => {
      const selected = link.dataset.nav === target;
      link.classList.toggle('is-current', selected);
      if (selected) link.setAttribute('aria-current', 'page');
      else link.removeAttribute('aria-current');
    });
  };
  selectFromHash();
  window.addEventListener('hashchange', selectFromHash);
  mobile.addEventListener('change', () => setMobileOpen(false));
})();
