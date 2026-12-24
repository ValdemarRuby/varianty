import { Controller } from "@hotwired/stimulus"

// Takes a selfie with a live camera preview on the page. The photo goes into
// the file input, so the form is submitted as usual.
// Browsers allow the live camera only over HTTPS or on localhost; elsewhere the
// button opens the phone's own camera app through the file input.
export default class extends Controller {
  static targets = ["input", "video", "preview", "placeholder", "start", "shoot", "message"]

  connect() {
    this.checkPhoto = this.checkPhoto.bind(this)
    this.form = this.inputTarget.form
    this.form.addEventListener("submit", this.checkPhoto)
  }

  disconnect() {
    this.form.removeEventListener("submit", this.checkPhoto)
    this.stop()
  }

  async start() {
    if (!navigator.mediaDevices?.getUserMedia) {
      this.inputTarget.setAttribute("capture", "user")
      this.inputTarget.click()
      return
    }

    this.say("")
    this.startTarget.disabled = true
    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: "user", width: { ideal: 1280 }, height: { ideal: 1280 } },
        audio: false
      })
      if (!this.element.isConnected) return stream.getTracks().forEach((track) => track.stop())
      this.stream = stream
      this.videoTarget.srcObject = stream
      await this.videoTarget.play()
      this.show("video")
    } catch (error) {
      this.stop()
      this.show(this.hasPhoto ? "preview" : "placeholder")
      this.say(error.name === "NotAllowedError"
        ? "Немає доступу до камери. Дозвольте його в браузері або виберіть фото з галереї."
        : "Не вдалося відкрити камеру. Виберіть фото з галереї.")
    } finally {
      this.startTarget.disabled = false
    }
  }

  shoot() {
    const video = this.videoTarget
    const side = Math.min(video.videoWidth, video.videoHeight)
    if (!side) return

    // The middle square, at most 800 px: sharp on a projector, quick to upload.
    const canvas = document.createElement("canvas")
    canvas.width = canvas.height = Math.min(side, 800)
    canvas.getContext("2d").drawImage(video, (video.videoWidth - side) / 2, (video.videoHeight - side) / 2,
      side, side, 0, 0, canvas.width, canvas.height)

    canvas.toBlob((blob) => {
      const files = new DataTransfer()
      files.items.add(new File([blob], "selfie.jpg", { type: "image/jpeg" }))
      this.inputTarget.files = files.files
      this.stop()
      this.changed()
    }, "image/jpeg", 0.9)
  }

  gallery() {
    this.inputTarget.removeAttribute("capture")
    this.inputTarget.click()
  }

  changed() {
    if (!this.hasPhoto) return

    this.stop()
    this.say("")
    this.previewTarget.src = URL.createObjectURL(this.inputTarget.files[0])
    this.startTarget.textContent = "🔄 Перезняти"
    this.show("preview")
  }

  // Runs before the form is sent.
  checkPhoto(event) {
    if (this.hasPhoto) return

    event.preventDefault()
    this.say("Спершу зробіть селфі 📷")
    this.element.scrollIntoView({ behavior: "smooth", block: "center" })
  }

  get hasPhoto() {
    return this.inputTarget.files.length > 0
  }

  show(name) {
    for (const part of ["video", "preview", "placeholder"]) {
      this[`${part}Target`].classList.toggle("hidden", part !== name)
    }
    this.shootTarget.classList.toggle("hidden", name !== "video")
    this.startTarget.classList.toggle("hidden", name === "video")
  }

  say(text) {
    this.messageTarget.textContent = text
  }

  stop() {
    this.stream?.getTracks().forEach((track) => track.stop())
    this.stream = null
  }
}
