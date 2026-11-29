$(function () {
  const $page = $('[data-preferences-page]');
  if (!$page.length) return;

  const $navItems = $page.find('[data-preferences-nav]');
  const $panels = $page.find('[data-preferences-panel]');
  const $formActions = $page.find('[data-preferences-form-actions]');
  const formSections = { email: true, appearance: true, gadgets: true, portal: true, security: true };

  const sectionFromHash = function () {
    const hash = (window.location.hash || '').replace(/^#/, '');
    if (hash && $navItems.filter('[data-preferences-nav="' + hash + '"]').length) {
      return hash;
    }
    return $navItems.first().attr('data-preferences-nav');
  };

  const activate = function (section) {
    $navItems.each(function () {
      const $btn = $(this);
      const active = $btn.attr('data-preferences-nav') === section;
      $btn.toggleClass('preferences-nav__item--active', active);
      $btn.attr('aria-current', active ? 'page' : null);
    });

    $panels.each(function () {
      const $panel = $(this);
      const active = $panel.attr('data-preferences-panel') === section;
      $panel.toggleClass('preferences-panel--active', active);
    });

    if ($formActions.length) {
      $formActions.toggle(!!formSections[section]);
    }

    if (window.history && window.history.replaceState) {
      const url = window.location.pathname + window.location.search + '#' + section;
      window.history.replaceState(null, '', url);
    } else {
      window.location.hash = section;
    }
  };

  $page.addClass('preferences-page--sections');

  $navItems.on('click', function () {
    activate($(this).attr('data-preferences-nav'));
  });

  activate(sectionFromHash());

  $(window).on('hashchange', function () {
    activate(sectionFromHash());
  });
});