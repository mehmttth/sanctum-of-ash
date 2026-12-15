"""Use Blender's sequencer to encode the optional Godot QA recording."""
from pathlib import Path
import sys
import bpy

root = Path(__file__).resolve().parents[1]
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
source = root / (args[0] if args else ".godot/review.avi")
target = root / "build" / "Sanctum-of-Ash-Motion.mp4"
target.parent.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
r = scene.render
r.resolution_x, r.resolution_y, r.resolution_percentage = 1280, 720, 100
r.fps, r.fps_base = 60, 1
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
editor = scene.sequence_editor_create()
strips = editor.strips if hasattr(editor, "strips") else editor.sequences
image = strips.new_movie("Godot viewport", str(source), 1, 1)
sound = strips.new_sound("Synthesized audio", str(source), 2, 1)
scene.frame_start, scene.frame_end = 4, image.frame_duration - 7
if image.frame_duration < 400 or abs(image.fps - 60) > 0.02:
    raise ValueError(f"Unexpected recording {image.frame_duration} frames at {image.fps} fps")
print(f"Recording {image.frame_duration} frames at {image.fps} fps with {sound.frame_duration} frames of sound")
image.blend_type = "ALPHA_OVER"
for frame, weight in [(4, 0.1), (13, 1), (scene.frame_end - 27, 1), (scene.frame_end, 0)]:
    image.blend_alpha = weight
    image.keyframe_insert(data_path="blend_alpha", frame=frame)
    sound.volume = weight
    sound.keyframe_insert(data_path="volume", frame=frame)
r.use_sequencer = True
r.use_file_extension = False
r.filepath = str(target)
if hasattr(r.image_settings, "media_type"):
    r.image_settings.media_type = "VIDEO"
r.image_settings.file_format = "FFMPEG"
r.ffmpeg.format = "MPEG4"
r.ffmpeg.codec = "H264"
r.ffmpeg.constant_rate_factor = "PERC_LOSSLESS"
r.ffmpeg.ffmpeg_preset = "GOOD"
r.ffmpeg.gopsize = 60
r.ffmpeg.audio_codec = "AAC"
r.ffmpeg.audio_mixrate = 48000
r.ffmpeg.audio_bitrate = 192
r.ffmpeg.audio_channels = "STEREO"
bpy.ops.render.render(animation=True)
print(f"Saved {target.name} ({target.stat().st_size:,} bytes)")
