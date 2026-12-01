module UrlConcern
  extend ActiveSupport::Concern

  private

  def signature_parameter_valid?
    url = Addressable::URI.parse(request.url)
    return false unless url.query_values && url.query_values["sig"]

    encoded_sig = url.query_values["sig"]
    sig = Base64.decode64(encoded_sig)
    # editing query_values with addressable returns sorted query parameters
    # upper case letters come before lower case letters
    # like "https://www.example.com/query?X=1&Y=2&a=3%b=4"
    url.query_values = url.query_values.except("sig")
    url_string = url.display_uri.to_s

    public_key = server.public_key
    digest = Digest::SHA256.base64digest(url_string)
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
      if params_array[0] == "thumbnail"
        imgproxy_options[:width] = params_array[1] if params_array[1].present?
        imgproxy_options[:height] = params_array[2] if params_array[2].present?
        imgproxy_options[:resizing_type] = request.params[:resize] if request.params[:resize].present?

        if request.params[:crop].present? && request.params[:crop] == "smart"
          # default is ce:0:0
          imgproxy_options[:gravity] = "sm"
        end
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
