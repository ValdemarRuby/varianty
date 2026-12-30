# Keeps people signed in after the phone closes the browser, so a player who
# lost the tab gets back into the game without typing anything.
Rails.application.config.session_store :cookie_store, key: "_varianty_session", expire_after: 30.days
