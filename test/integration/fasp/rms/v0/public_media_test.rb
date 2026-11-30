require "test_helper"

class Fasp::Rms::V0::PublicMediaTest < ActionDispatch::IntegrationTest
  test "with invalid signature access is prohibited" do
    file_id = media_files(:avatar).id
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/376926767.png"
    sig = create_signature
    invalid_sig = sig + "9g==\n"

    get fasp_rms_path(id: file_id, namespace: "mastodon-example-com", ext: "png"), params: { sig: invalid_sig }, as: :json

    assert_response :not_found
  end

  test "valid request with accessible medium" do
    file_id = media_files(:avatar).id
    any = "thumbnail/500"
    params = { crop: "center", resize: "fit" }
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{file_id}/#{any}.png?crop=center&resize=fit"
    sig = create_signature
    get fasp_rms_path(id: file_id, namespace: "mastodon-example-com", ext: "png", any: any, sig: sig, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to  "http://localhost:8080/zaMGjDQ1mua6XZETgq_zjN8A4yD8ctz-4Gu422po6_E/rs:fit/c:center/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid request without :any path segment" do
    file_id = media_files(:avatar).id
    any = nil
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{file_id}.png"
    sig = create_signature
    get fasp_rms_path(id: file_id, namespace: "mastodon-example-com", ext: "png", sig: sig), headers: { "Accept" =>  "image/png" }, as: :json

    assert_redirected_to "http://localhost:8080/Qb-vPRGOowynBtJpn9JK_quPUgar2xncdUL0AkRMbHg/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid signature request with invalid id returns a 404 status" do
    file_id = 12345567
    any = "/s/300/400"
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{any}/#{file_id}.png"
    sig = create_signature
    get fasp_rms_path(id: file_id, namespace: "mastodon-example-com", ext: "png", any: any, sig: sig), as: :json

    assert_response :not_found
  end

  private

  def create_signature
    file_ext = Rack::Mime::MIME_TYPES.key(media_files(:avatar).content_type)
    server = fasp_base_servers(:mastodon_server)
    private_pem = server.fasp_private_key_pem
    key = OpenSSL::PKey.read(private_pem)

    server.update!(public_key_pem: key.public_to_pem)
    digest = Digest::SHA256.base64digest(@url)
    sign = key.sign(nil, digest)
    Base64.encode64(sign)
  end
end
