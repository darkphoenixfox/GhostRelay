// The Library (D-152) as the open views use it: loaded once, replaced when the
// Library screen saves. The 3D view reads it for models; the forms for choices.
import { useEffect, useState } from "react";
import { api, type Media } from "./api";
import { emptyLibrary, type Library } from "../../shared/library.ts";

export const libraryStore: { value: Library; media: Media } = { value: emptyLibrary(), media: { scenes: [], sounds: [], music: [] } };

/** The Library and the media lists, fetched when the view opens. */
export function useLibrary(): [Library, Media, (l: Library) => void, () => void] {
  const [lib, setLib] = useState<Library>(libraryStore.value);
  const [media, setMedia] = useState<Media>(libraryStore.media);
  const reloadMedia = () => {
    api.media().then((m) => {
      libraryStore.media = m;
      setMedia(m);
    }).catch(() => {});
  };
  useEffect(() => {
    api.library().then((l) => {
      libraryStore.value = l;
      setLib(l);
    }).catch(() => {});
    reloadMedia();
  }, []);
  return [lib, media, (l) => {
    libraryStore.value = l;
    setLib(l);
  }, reloadMedia];
}

/** A name of the Library for a list: its id, and its name when that is not a translation key. */
export const shown = (id: string, name?: string) => (name && !/^[A-Z0-9_]+$/.test(name) ? `${id} · ${name}` : id);
