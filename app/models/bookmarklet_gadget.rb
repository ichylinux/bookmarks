class BookmarkletGadget
  include Gadget

  def title
    I18n.t('gadgets.bookmarklet.title')
  end

  def entries
    @entries ||= Bookmarklet.where(user_id: user.id).not_deleted.order(updated_at: :desc)
  end
end
