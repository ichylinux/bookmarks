require 'uri'

class BookmarkletsController < ApplicationController
  before_action :preload_bookmarklet, only: %i[destroy toggle_done]

  def index
    head :not_found and return unless current_user.preference.use_bookmarklet?

    @filter = params[:filter].presence_in(%w[all not_done done]) || 'not_done'
    scope = Bookmarklet.where(user_id: current_user.id).not_deleted
    scope = scope.not_done if @filter == 'not_done'
    scope = scope.done_reads if @filter == 'done'
    @bookmarklets = scope.order(updated_at: :desc)
  end

  def create
    head :not_found and return unless current_user.preference.use_bookmarklet?

    @bookmarklet = Bookmarklet.register!(
      current_user,
      url: bookmarklet_params[:url],
      title: bookmarklet_params[:title]
    )

    if params[:return_to] == 'dashboard'
      if request.xhr?
        head :ok
      else
        redirect_to root_path
      end
    else
      redirect_to root_path, notice: t('bookmarklets.created')
    end
  rescue ActiveRecord::RecordInvalid => e
    @bookmarklet = e.record || Bookmarklet.new(bookmarklet_params)
    message = @bookmarklet.errors.full_messages.to_sentence.presence || t('bookmarklets.create_failed')
    if params[:return_to] == 'dashboard' && request.xhr?
      render plain: message, status: :unprocessable_entity
    else
      redirect_to root_path, alert: message
    end
  end

  def toggle_done
    head :not_found and return unless current_user.preference.use_bookmarklet?

    @bookmarklet.transaction do
      @bookmarklet.update!(done: !@bookmarklet.done?)
    end

    render json: { done: @bookmarklet.done? }
  end

  def destroy
    head :not_found and return unless current_user.preference.use_bookmarklet?

    @bookmarklet.destroy_logically!

    if request.xhr?
      head :ok
    else
      redirect_to bookmarklets_path, notice: t('bookmarklets.destroyed')
    end
  end

  def gadget
    head :not_found and return unless current_user.preference.use_bookmarklet?

    @gadget = BookmarkletGadget.new(current_user)
    assign_entry_link_states(@gadget.entries.map(&:url))
    render layout: false
  end

  def fetch_title
    head :not_found and return unless current_user.preference.use_bookmarklet?

    raw_url = params[:url].to_s.strip
    raise ArgumentError, 'blank url' if raw_url.blank?

    response = SafeHttp.get(raw_url)
    title = Nokogiri::HTML(response.body).at('title')&.text&.strip
    raise 'no title' if title.blank?

    render plain: title
  rescue StandardError
    head :ok
  end

  private

  def preload_bookmarklet
    @bookmarklet = Bookmarklet.not_deleted.find_by(id: params[:id], user_id: current_user.id)
    head :not_found and return unless @bookmarklet
  end

  def bookmarklet_params
    params.require(:bookmarklet).permit(:url, :title)
  end

end
