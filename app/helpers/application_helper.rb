module ApplicationHelper
  # Inline SVG QR code for a URL.
  def qr_svg(url, size: 240)
    qr = RQRCode::QRCode.new(url)
    qr.as_svg(
      color: "0b2c1d",
      shape_rendering: "crispEdges",
      module_size: 6,
      standalone: true,
      use_path: true
    ).html_safe
  end

  # Avatar: selfie thumbnail if attached, else colored initial.
  def player_avatar(user, size: 72, answered: false)
    inner =
      if user.selfie.attached?
        # Use the original (CSS crops via object-fit) to avoid depending on
        # libvips/imagemagick being installed. Falls back to initial on error.
        begin
          image_tag(rails_blob_path(user.selfie, only_path: true),
                    alt: user.name, class: "avatar-img", loading: "lazy")
        rescue StandardError
          content_tag(:span, user.initial, class: "avatar-initial",
                      style: "background:#{user.avatar_color}")
        end
      else
        content_tag(:span, user.initial, class: "avatar-initial",
                    style: "background:#{user.avatar_color}")
      end

    check = answered ? content_tag(:span, "✓", class: "avatar-check") : "".html_safe

    content_tag(:div, class: "avatar #{'answered' if answered}", style: "--sz:#{size}px") do
      safe_join([inner, check, content_tag(:div, user.name, class: "avatar-name")])
    end
  end
end
