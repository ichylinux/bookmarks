$(document).ready(() => {
  const BOOKMARKLET_HEADER_SELECTOR = '.title--gadget-with-icon[data-gadget-icon="bookmarklet"]';
  const BOOKMARKLET_ENTRY_SELECTOR = '#bookmarklet_gadget .bookmarklet-gadget-entry';
  const TAP_MOVE_THRESHOLD_PX = 10;

  function reloadGadget(gadgetUrl) {
    $.get(gadgetUrl, { format: 'html' }, function(html) {
      const $fragment = $('<div>').html(html);
      $('#bookmarklet_gadget').replaceWith($fragment.find('#bookmarklet_gadget'));
      $('#bookmarklet-new-dialog').replaceWith($fragment.find('#bookmarklet-new-dialog'));
    });
  }

  $(document).on('mousedown touchstart', '.bookmarklet-gadget-new-link', function(e) {
    e.stopPropagation();
  });

  $(document).on('mousedown touchstart', BOOKMARKLET_HEADER_SELECTOR, function(e) {
    if ($(e.target).closest('.bookmarklet-gadget-new-link').length) return;
    e.stopPropagation();
  });

  $(document).on('click', BOOKMARKLET_HEADER_SELECTOR, function(e) {
    if (!MOBILE_MQ.matches) return;
    if ($(e.target).closest('.bookmarklet-gadget-new-link').length) return;
    e.stopPropagation();
    $(this).toggleClass('title--gadget-actions-visible');
  });

  $(document).on('touchstart', function(e) {
    if (!MOBILE_MQ.matches) return;
    if ($(e.target).closest(BOOKMARKLET_HEADER_SELECTOR).length) return;
    $(BOOKMARKLET_HEADER_SELECTOR).removeClass('title--gadget-actions-visible');
  });

  $(document).on('click', '.bookmarklet-gadget-new-link', function(e) {
    e.preventDefault();
    const dialogId = $(this).data('dialog');
    const dialog = document.getElementById(dialogId);
    if (dialog) dialog.showModal();
  });

  $(document).on('click', '.bookmarklet-new-dialog', function(e) {
    if (e.target === this) this.close();
  });

  $(document).on('ajax:success', '.bookmarklet-new-dialog__form', function() {
    const $form = $(this);
    const dialog = document.getElementById('bookmarklet-new-dialog');
    const gadgetUrl = $form.data('gadgetUrl');

    if (dialog) dialog.close();
    $form[0].reset();

    if (gadgetUrl) reloadGadget(gadgetUrl);
  });

  $(document).on('ajax:error', '.bookmarklet-new-dialog__form', function(e) {
    const xhr = (e.originalEvent || e).detail[2];
    alert((xhr && xhr.responseText) || 'エラーが発生しました');
  });

  $(document).on('touchstart', BOOKMARKLET_ENTRY_SELECTOR, function(e) {
    if (!MOBILE_MQ.matches) return;
    if ($(e.target).closest('.bookmarklet-mark-read-btn').length) return;
    const t = (e.originalEvent.touches && e.originalEvent.touches[0]) || e;
    $(this).data('tapStartX', t.clientX);
    $(this).data('tapStartY', t.clientY);
  });

  $(document).on('touchend', BOOKMARKLET_ENTRY_SELECTOR, function(e) {
    if (!MOBILE_MQ.matches) return;
    if ($(e.target).closest('.bookmarklet-mark-read-btn').length) return;
    const $li = $(this);
    const changed = (e.originalEvent.changedTouches && e.originalEvent.changedTouches[0]) || null;
    if (!changed) return;

    const startX = $li.data('tapStartX');
    const startY = $li.data('tapStartY');
    if (typeof startX === 'number' && typeof startY === 'number') {
      if (Math.abs(changed.clientX - startX) > TAP_MOVE_THRESHOLD_PX ||
          Math.abs(changed.clientY - startY) > TAP_MOVE_THRESHOLD_PX) {
        return;
      }
    }

    $li.siblings().removeClass('bookmarklet-read-visible');
    $li.toggleClass('bookmarklet-read-visible');
  });

  $(document).on('touchstart', function(e) {
    if (!MOBILE_MQ.matches) return;
    if (!$(e.target).closest(BOOKMARKLET_ENTRY_SELECTOR).length) {
      $(BOOKMARKLET_ENTRY_SELECTOR).removeClass('bookmarklet-read-visible');
    }
  });

  $(document).on('click', '.bookmarklet-mark-read-btn', function(e) {
    e.preventDefault();
    e.stopPropagation();
    const $btn = $(this);
    const url = $btn.data('url');
    const gadgetUrl = $('#bookmarklet-new-dialog .bookmarklet-new-dialog__form').data('gadgetUrl');

    $.ajax({
      url: url,
      type: 'PATCH',
      dataType: 'json',
      data: { authenticity_token: $('meta[name="csrf-token"]').attr('content') },
      success: function(data) {
        if (data.done && gadgetUrl) {
          reloadGadget(gadgetUrl);
        }
      }
    });
  });
});
