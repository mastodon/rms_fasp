module UrlConcern
  extend ActiveSupport::Concern

  private

  def signature_parameter_valid?
    url = Addressable::URI.parse(request.url)
    url.path = "/rms/v0/p/#{request.params['namespace']}/#{request.params['id']}"
    encoded_sig = request.params["sig"]
    sig = Base64.urlsafe_decode64(encoded_sig)
    url.query_values = {}
    url_string = url.display_uri.to_s

    public_key = server.public_key
    digest = Digest::SHA256.digest(url_string)
    return false unless public_key.verify(nil, sig, digest)

    true
  end

  def parse_url_request
    url = "s3://#{ENV.fetch("S3_BUCKET")}/#{storage_request.media_file_id}"
    imgproxy_options = {}
    imgproxy_options[:format] = request.params[:ext] if request.params[:ext].present?

    if params[:any].present?
      params_array = params[:any].split("/")
      if params_array[1] == "image"

        if request.params["wh"].present?
          width = select_width
          imgproxy_options[:width] = width if width.present?
        end
        # TODO: add palceholder implementation
        # elsif params_array[1] == "placeholder"
        #   # need to add blurhash and thumbhash to media_files table
        #   # and create those representations on save
        #   storage.media_file.blurhash if params_array[2] == "blurhash"
        #   storage.media_file.thumbhash if params_array[2] == "thumbhash"
      end
    end

    Imgproxy.url_for(
      url,
      imgproxy_options
    )
  end

  def storage_request
    @storage_request ||= StorageRequest.ok.find_by!(id: params[:id], fasp_base_server_id: server.id)
  end

  def server
    @server ||= FaspBase::Server.find_by!(namespace: request.params["namespace"])
  end

  def select_width
    return if request.params["wh"].to_i > max_width
    return if request.params["wh"].to_i < 300

    capped_size_options.first
  end

  def capped_size_options
    size_options.delete_if { |e| e > max_width || e < request.params["wh"].to_i }.sort
  end

  def max_width
    @max_width = @storage_request.media_file.width
  end

  def size_options
    @size_options = [ 300, 600, 1200, 2000 ]
  end
end
