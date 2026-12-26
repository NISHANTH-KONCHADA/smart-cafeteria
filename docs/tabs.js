const SUBNAVS = {
    overview: [],
    api: [
        ['Authentication', 's-auth'],
        ['Menu', 's-menu'],
        ['Slots', 's-slots'],
        ['Orders', 's-orders'],
        ['Tokens', 's-tokens'],
        ['Queue', 's-queue'],
        ['WebSockets', 's-ws'],
    ],
    user: [
        ['Student', 'u-student'],
        ['Staff', 'u-staff'],
        ['Admin', 'u-admin'],
        ['Flow', 'u-flow'],
    ],
    dev: [
        ['Backend', 'd-backend'],
        ['Flutter App', 'd-flutter'],
        ['Admin Panel', 'd-admin'],
        ['Cloud Stack', 'd-cloud'],
        ['Diagrams', 'd-diagrams'],
    ],
    report: [
        ['Abstract', 'r-abstract'],
        ['Objectives', 'r-objectives'],
        ['Architecture', 'r-architecture'],
        ['Features', 'r-features'],
        ['Tech Stack', 'r-stack'],
    ],
};

let currentTab = 'overview';

function renderSubnav(tabId) {
    const bar = document.getElementById('subnav');
    const linksWrap = document.getElementById('subnav-links');
    const search = document.getElementById('search-input');
    const items = SUBNAVS[tabId] || [];

    if (items.length === 0) {
        bar.style.display = 'none';
        return;
    }

    bar.style.display = 'flex';
    linksWrap.innerHTML = items
        .map(([label, id]) => `<a class="subnav-link" onclick="scrollToId('${id}')">${label}</a>`)
        .join('');
    if (search) search.value = '';
}

function showTab(tabId, el) {
    currentTab = tabId;
    document.querySelectorAll('.tab-panel').forEach((panel) => {
        panel.classList.remove('active');
    });

    const target = document.getElementById(tabId);
    if (target) target.classList.add('active');

    document.querySelectorAll('.tab-btn').forEach((btn) => {
        btn.classList.toggle('active', el ? btn === el : btn.dataset.tab === tabId);
    });

    renderSubnav(tabId);
    window.scrollTo({ top: 0, behavior: 'instant' });
}

function scrollToId(id) {
    const el = document.getElementById(id);
    if (el) {
        el.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
}

function toggle(headerEl) {
    const bodyEl = headerEl.nextElementSibling;
    if (bodyEl) bodyEl.classList.toggle('open');
}

function filterDocs(query) {
    const q = query.trim().toLowerCase();
    const panel = document.getElementById(currentTab);
    if (!panel) return;

    panel.querySelectorAll('.endpoint-card').forEach((card) => {
        card.style.display = !q || card.textContent.toLowerCase().includes(q) ? '' : 'none';
    });

    document.querySelectorAll('#subnav-links .subnav-link').forEach((link) => {
        link.style.display = !q || link.textContent.toLowerCase().includes(q) ? '' : 'none';
    });
}

function toggleTheme() {
    const isDark = document.documentElement.classList.toggle('dark');
    try {
        localStorage.setItem('sc-docs-theme', isDark ? 'dark' : 'light');
    } catch (_) {}
    updateThemeIcon(isDark);
}

function updateThemeIcon(isDark) {
    const btn = document.getElementById('theme-toggle');
    if (btn) btn.textContent = isDark ? '☀' : '☾';
}

document.addEventListener('DOMContentLoaded', () => {
    const isDark = document.documentElement.classList.contains('dark');
    updateThemeIcon(isDark);
    renderSubnav('overview');
});
