extends Node3D

var webxr_interface
var _diagnostics_timer := 0.0

func _ready() -> void:
  $CanvasLayer.visible = false
  get_viewport().size_changed.connect(_layout_guide)
  $CanvasLayer/Button.pressed.connect(self._on_button_pressed)

  webxr_interface = XRServer.find_interface("WebXR")
  if webxr_interface:
    # WebXR uses a lot of asynchronous callbacks, so we connect to various
    # signals in order to receive them.
    webxr_interface.session_supported.connect(self._webxr_session_supported)
    webxr_interface.session_started.connect(self._webxr_session_started)
    webxr_interface.session_ended.connect(self._webxr_session_ended)
    webxr_interface.session_failed.connect(self._webxr_session_failed)

    webxr_interface.select.connect(self._webxr_on_select)
    webxr_interface.selectstart.connect(self._webxr_on_select_start)
    webxr_interface.selectend.connect(self._webxr_on_select_end)

    webxr_interface.squeeze.connect(self._webxr_on_squeeze)
    webxr_interface.squeezestart.connect(self._webxr_on_squeeze_start)
    webxr_interface.squeezeend.connect(self._webxr_on_squeeze_end)

    # This returns immediately - our _webxr_session_supported() method
    # (which we connected to the "session_supported" signal above) will
    # be called sometime later to let us know if it's supported or not.
    webxr_interface.is_session_supported("immersive-vr")
  else:
    _webxr_session_supported("immersive-vr", false)

  $XROrigin3D/LeftController.button_pressed.connect(self._on_left_controller_button_pressed)
  $XROrigin3D/LeftController.button_released.connect(self._on_left_controller_button_released)

func _webxr_session_supported(session_mode: String, supported: bool) -> void:
  if session_mode == 'immersive-vr':
    $CanvasLayer/Button.visible = supported
    $CanvasLayer.visible = true
    _layout_guide()

func _layout_guide() -> void:
  var guide := $CanvasLayer/Guide
  var compact := get_viewport().get_visible_rect().size.x < 545
  var width := 298 if compact else 518
  if $CanvasLayer/Button.visible:
    guide.text = "Lewy drążek · ruch      Prawy drążek · obrót      Prawy spust · teleport"
    if compact:
      guide.text = "Lewy · ruch   Prawy · obrót   Spust · teleport"
  else:
    guide.text = "Otwórz tę stronę w goglach z obsługą WebXR."
    if compact:
      guide.text = "Otwórz stronę w goglach WebXR."
  guide.add_theme_font_size_override("font_size", 13 if compact else 15)
  guide.offset_left = -width / 2.0
  guide.offset_right = width / 2.0

func _on_button_pressed() -> void:
  # We want an immersive VR session, as opposed to AR ('immersive-ar') or a
  # simple 3DoF viewer ('viewer').
  webxr_interface.session_mode = 'immersive-vr'
  # 'bounded-floor' is room scale, 'local-floor' is a standing or sitting
  # experience (it puts you 1.6m above the ground if you have 3DoF headset),
  # whereas as 'local' puts you down at the ARVROrigin.
  # This list means it'll first try to request 'bounded-floor', then
  # fallback on 'local-floor' and ultimately 'local', if nothing else is
  # supported.
  webxr_interface.requested_reference_space_types = 'bounded-floor, local-floor, local'
  # In order to use 'local-floor' or 'bounded-floor' we must also
  # mark the features as required or optional.
  webxr_interface.required_features = 'local-floor'
  webxr_interface.optional_features = 'bounded-floor'

  # This will return false if we're unable to even request the session,
  # however, it can still fail asynchronously later in the process, so we
  # only know if it's really succeeded or failed when our
  # _webxr_session_started() or _webxr_session_failed() methods are called.
  if not webxr_interface.initialize():
    OS.alert("Failed to initialize WebXR")
    return

func _webxr_session_started() -> void:
  $CanvasLayer.visible = false
  # This tells Godot to start rendering to the headset.
  $Preview.visible = false
  $XROrigin3D.visible = true
  $XROrigin3D/XRCamera3D.make_current()
  get_viewport().physics_object_picking = false
  get_viewport().use_xr = true
  # This will be the reference space type you ultimately got, out of the
  # types that you requested above. This is useful if you want the game to
  # work a little differently in 'bounded-floor' versus 'local-floor'.
  print ("Reference space type: " + webxr_interface.reference_space_type)

func _webxr_session_ended() -> void:
  $CanvasLayer.visible = true
  # If the user exits immersive mode, then we tell Godot to render to the web
  # page again.
  get_viewport().use_xr = false
  if OS.has_feature("web"):
    _restore_web_viewport()
  $XROrigin3D.visible = false
  $Preview.visible = true
  $Preview.make_current()

func _restore_web_viewport() -> void:
  # W Godot 4.3 GLES3 bufor po odłączeniu tekstur XR może nadal mieć
  # dwie warstwy. Wymuś jego ponowne utworzenie w trybie mono.
  # Podczas tej zmiany silnik ustawia filtr poprzedniego typu tekstury
  # (2D_ARRAY). Izolujemy tę operację od tekstur sceny i przywracamy stan.
  var canvas = JavaScriptBridge.get_interface("document").getElementById("canvas")
  var gl = canvas.getContext("webgl2") if canvas else null
  var previous
  var temporary
  if gl:
    previous = gl.getParameter(gl.TEXTURE_BINDING_2D_ARRAY)
    temporary = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D_ARRAY, temporary)
  var viewport_rid := get_viewport().get_viewport_rid()
  var window_size := get_window().size
  RenderingServer.viewport_set_size(viewport_rid, 2, 2)
  RenderingServer.viewport_set_size(viewport_rid, window_size.x, window_size.y)
  if gl:
    if previous and gl.isTexture(previous):
      gl.bindTexture(gl.TEXTURE_2D_ARRAY, previous)
    gl.deleteTexture(temporary)

func _webxr_session_failed(message: String) -> void:
  OS.alert("Failed to initialize: " + message)

func _on_left_controller_button_pressed(button: String) -> void:
  print ("Button pressed: " + button)

func _on_left_controller_button_released(button: String) -> void:
  print ("Button release: " + button)

func _process(delta: float) -> void:
  _diagnostics_timer -= delta
  if _diagnostics_timer > 0.0:
    return
  _diagnostics_timer = 0.5
  var thumbstick_vector: Vector2 = $XROrigin3D/LeftController.get_vector2("thumbstick")
  if thumbstick_vector != Vector2.ZERO:
    print ("Left thumbstick position: " + str(thumbstick_vector))

func _webxr_on_select(input_source_id: int) -> void:
  print("Select: " + str(input_source_id))

  var tracker: XRPositionalTracker = webxr_interface.get_input_source_tracker(input_source_id)
  if not tracker:
    return
  var pose := tracker.get_pose('default')
  if pose:
    print(pose.transform.origin)
  var right := $XROrigin3D/RightController
  if tracker == XRServer.get_tracker(right.tracker):
    right.request_teleport()

func _webxr_on_select_start(input_source_id: int) -> void:
  print("Select Start: " + str(input_source_id))

func _webxr_on_select_end(input_source_id: int) -> void:
  print("Select End: " + str(input_source_id))

func _webxr_on_squeeze(input_source_id: int) -> void:
  print("Squeeze: " + str(input_source_id))

func _webxr_on_squeeze_start(input_source_id: int) -> void:
  print("Squeeze Start: " + str(input_source_id))

func _webxr_on_squeeze_end(input_source_id: int) -> void:
  print("Squeeze End: " + str(input_source_id))
