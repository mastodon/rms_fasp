module UrlConcern
  SIZE_OPTIONS = [ 300, 600, 1200, 2000 ].freeze

  extend ActiveSupport::Concern

  private

  def signature_parameter_valid?
    encoded_request_signature = request.params["sig"]
    url_without_signature = request.url.split("/#{encoded_request_signature}")[0]

    decoded_signature = Base64.urlsafe_decode64(encoded_request_signature)
    public_key = server.public_key
    digest = Digest::SHA256.digest(url_without_signature)
    return false unless public_key.verify(nil, decoded_signature, digest)

    true
  end

  def parse_url_request
    url = "s3://#{ENV.fetch("S3_BUCKET")}/#{storage_request.media_file_id}"
    imgproxy_options = {}
    imgproxy_options[:format] = request.params[:ext] if request.params[:ext].present?

    set_representation_option(imgproxy_options) if params[:any].present?

    Imgproxy.url_for(
      url,
      imgproxy_options
    )
  end

  def set_representation_option(imgproxy_options)
    params_array = params[:any].split("/")
    if params_array[1] == "image"
      imgproxy_options[:width] = select_width if select_width.present?
    end
  end

  def storage_request
    @storage_request ||= StorageRequest.ok.find_by!(id: params[:id], fasp_base_server_id: server.id)
  end

  def server
    @server ||= FaspBase::Server.find_by!(namespace: request.params["namespace"])
  end

  def select_width
    return unless request.params["wh"].present?
    return if width_hint > max_width
    return if max_width < SIZE_OPTIONS.first

    capped_size_options.first
  end

  def capped_size_options
    SIZE_OPTIONS.reject { |e| e > max_width || e < width_hint }
  end

  def max_width
    @max_width ||= @storage_request.media_file.width
  end

  def width_hint
    @width_hint ||= request.params["wh"].to_i
  end
end
