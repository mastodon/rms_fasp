class ProcessStorageRequestJob < ApplicationJob
  def perform(storage_request)
    return unless storage_request.ap_object.public? && storage_request.media_file.nil?

    response = HTTPX.plugin(:follow_redirects).get(storage_request.file_url)
    response.raise_for_status

    if response.headers["cache-control"]&.match?(/no-store|private/)
      storage_request.reject!("private")
      return
    end

    unless response.headers["content-type"].match?(/^image\//)
      storage_request.reject!("unsupported")
      return
    end

    StorageRequest.transaction do
      storage_request.media_file = get_media_file(response)
      storage_request.ok!
      storage_request.send_create_hook
    end
  rescue HTTPX::Error => e
    if e.status.in?(400...500)
      storage_request.reject!("unreachable")
    else
      raise e
    end
  end

  private

  def get_media_file(response)
    Tempfile.create(mode: File::RDWR, binmode: true) do |f|
      sha512 = Digest::SHA512.new
      response.body.each do |chunk|
        f.write(chunk)
        sha512.update(chunk)
      end
      f.rewind
      sha512 = sha512.hexdigest

      media_file = MediaFile.where(file_size: f.size, sha512:).first
      return media_file if media_file

      # TODO: Consider replacing this with `fastimage`
      image = Vips::Image.new_from_file(f.path)
      content_type = response.headers["content-type"].split(";").first
      media_file = MediaFile.create!(
        file_size: f.size,
        content_type:,
        sha512:,
        width: image.width,
        height: image.height
      )
      media_file.s3_object.put(body: f)
      media_file
    end
  end
end
