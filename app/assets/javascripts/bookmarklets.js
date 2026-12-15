window.bookmarklets = window.bookmarklets || {};
const bookmarklets = window.bookmarklets;

bookmarklets.fetch_title_from_url = function(button) {
  const form = $(button).closest('form');
  const fetchPath = $(button).data('url');
  const url = $.trim(form.find('#bookmarklet_url').val() || '');
  if (url === '') {
    alert($(button).data('bookmarkletUrlRequiredMessage'));
    return;
  }

  $.get(fetchPath, { url: url })
    .done((title) => {
      const t = $.trim(title);
      if (t === '') {
        alert($(button).data('bookmarkletTitleFetchFailedMessage'));
        return;
      }
      form.find('#bookmarklet_title').val(t);
    })
    .fail(function() {
      alert($(button).data('bookmarkletTitleFetchFailedMessage'));
    });
};
