module UrlConcern
  extend ActiveSupport::Concern

  private

  def signature_parameter_valid?
    url = Addressable::URI.parse(request.url)
    url.path = "/rms/#{request.params['namespace']}/#{request.params['id']}"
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
    storage = StorageRequest.ok.find_by!(id: params[:id], fasp_base_server_id: server.id)

    url = "s3://#{ENV.fetch("S3_BUCKET")}/#{storage.media_file_id}"
    imgproxy_options = {}
    imgproxy_options[:format] = request.params[:ext] if request.params[:ext].present?

    if params[:any].present?
      params_array = params[:any].split("/")
      if params_array[1] == "thumbnail"
        # currently just translates requested width and height to imageproxy, not picking best preset
        imgproxy_options[:width] = request.params["wh"] if request.params["wh"].present?
        imgproxy_options[:height] = request.params["hh"] if request.params["hh"].present?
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

  def server
    @server ||= FaspBase::Server.find_by!(namespace: request.params["namespace"])
  end
end
