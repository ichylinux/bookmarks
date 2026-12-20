window.bookmarklets = window.bookmarklets || {};
const bookmarklets = window.bookmarklets;

bookmarklets.toggle_done = function(checkbox) {
  const $checkbox = $(checkbox);
  const $tr = $checkbox.closest('tr');
  const $form = $checkbox.closest('form');
  $.ajax({
    url: $form.attr('action'),
    type: 'PATCH',
    dataType: 'json',
    data: { authenticity_token: $('meta[name="csrf-token"]').attr('content') },
    success: function(data) {
      $checkbox.prop('checked', data.done);
      $tr.toggleClass('bookmarklet-read', data.done);
    },
    error: function() {
      $checkbox.prop('checked', !$checkbox.prop('checked'));
    }
  });
};

$(document).on('change', '.bookmarklet-done-form input[type=checkbox]', function() {
  bookmarklets.toggle_done(this);
});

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
