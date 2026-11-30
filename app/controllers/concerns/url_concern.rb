module UrlConcern
  extend ActiveSupport::Concern

  def verify_signature_parameter
    url = Addressable::URI.parse(request.url)
    raise FaspBase::Error unless url.query_values && url.query_values["sig"]

    encoded_sig = url.query_values["sig"]
    sig = Base64.decode64(encoded_sig)
    # editing query_values with addressable returns sorted query parameters
    # upper case letters come before lower case letters
    # like "https://www.example.com/query?X=1&Y=2&a=3%b=4"
    url.query_values = url.query_values.except("sig")
    url_string = url.display_uri.to_s

    public_pem = server.public_key_pem
    public_key = OpenSSL::PKey.read(public_pem)
    digest = Digest::SHA256.base64digest(url_string)
    raise FaspBase::Error unless public_key.verify(nil, sig, digest)

    true
  end

  def parse_url_request
    # do we need to check the state of the storage request here? or is it safe
    # to assume, when something is stored in MediaFile, it's public?
    # join mediafile when blurhash is handeled
    storage = StorageRequest.find_by(media_file_id: params[:id])
    raise ActiveRecord::RecordNotFound unless storage && storage.state == "ok"

    url = "s3://#{ENV.fetch("S3_BUCKET")}/#{params[:id]}"
    method_params = {}
    if request.params[:crop].present? && request.params[:crop] == "smart"
      # default is ce:0:0
      method_params[:gravity] = "sm"
    end
    method_params[:resizing_type] = request.params[:resize] if request.params[:resize].present?

    # how do we decide what has precedence?
    format = request.headers["Accept"].split("/")[1] if request.headers["Accept"].is_a?(String)
    ext_param = request.params[:ext] if request.params[:ext].present?
    method_params[:format] = ext_param || format

    Imgproxy.url_for(
      url,
      method_params
    )
  end

  private

  def server
    return unless request.params["namespace"].present?

    FaspBase::Server.find_by(namespace: request.params["namespace"])
  end
end
