require 'uri'

class BookmarkletsController < ApplicationController
  def new
    head :not_found and return unless current_user.preference.use_bookmarklet?

    @bookmarklet = Bookmarklet.new(
      url: params[:url].to_s,
      title: params[:title].to_s
    )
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
    if params[:return_to] == 'dashboard' && request.xhr?
      render plain: @bookmarklet.errors.full_messages.to_sentence.presence || t('bookmarklets.create_failed'),
             status: :unprocessable_entity
    else
      render :new, status: :unprocessable_entity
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
    url = safe_fetch_title_url!(raw_url)

    conn = Faraday.new do |f|
      f.options.timeout = 5
      f.options.open_timeout = 5
      f.response :follow_redirects
    end

    response = conn.get(url)
    title = Nokogiri::HTML(response.body).at('title')&.text&.strip
    raise 'no title' if title.blank?

    render plain: title
  rescue StandardError
    head :ok
  end

  private

  def bookmarklet_params
    params.require(:bookmarklet).permit(:url, :title)
  end

  def safe_fetch_title_url!(raw_url)
    uri = URI.parse(raw_url)
    raise ArgumentError, 'invalid url' unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
    raise ArgumentError, 'invalid host' if uri.host.blank?

    uri.to_s
  rescue URI::InvalidURIError
    raise ArgumentError, 'invalid url'
  end
end
