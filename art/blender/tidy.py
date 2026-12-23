"""What must not end up in a .blend that others can open."""
import bpy


def forget_folders():
    """Blender's file browser starts in the documents of whoever saved the file, and keeps that path, user name and all."""
    for screen in bpy.data.screens:
        for area in screen.areas:
            for space in area.spaces:
                if space.type == "FILE_BROWSER" and space.params:
                    # The longer one first: the end of an old text stays in the file otherwise.
                    space.params.directory = b"/" * 1000
                    space.params.directory = b"//"
