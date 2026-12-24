module ApplicationHelper
  GAME_STATUSES = {
    "lobby" => ["Лобі", "writing"],
    "in_progress" => ["Триває", "voting"],
    "finished" => ["Завершено", "results"]
  }.freeze

  # Data attributes that make an element count down to the end of the phase.
  def timer_data(round, controllers: "timer")
    data = { controller: controllers }
    if round&.ends_at
      data[:timer_ends_at_value] = (round.ends_at.to_f * 1000).to_i
      data[:timer_total_value] = round.duration
    end
    data
  end

  ALL_CATEGORIES = "Усі категорії".freeze

  def game_category_name(game)
    Question::CATEGORIES.fetch(game.category, ALL_CATEGORIES)
  end

  # Options for a new game, with the number of questions; empty ones can't be chosen.
  def game_category_options
    counts = Question.global.group(:category).count
    all = ["#{ALL_CATEGORIES} (#{Question.global.for_category(nil).count})", ""]
    [all] + Question::CATEGORIES.map do |key, name|
      count = counts.fetch(key, 0)
      ["#{name} (#{count})", key, { disabled: count.zero? }]
    end
  end

  def game_status_pill(game)
    label, color = GAME_STATUSES.fetch(game.status)
    content_tag(:span, label, class: "pill #{color}")
  end

  # Inline SVG QR code for a URL.
  def qr_svg(url)
    qr = RQRCode::QRCode.new(url)
    qr.as_svg(
      color: "0b2c1d",
      shape_rendering: "crispEdges",
      module_size: 6,
      standalone: true,
      use_path: true,
      viewbox: true # lets CSS scale it to the projector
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
