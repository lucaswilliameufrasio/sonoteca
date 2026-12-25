DROP INDEX plays_track;
ALTER TABLE plays DROP CONSTRAINT plays_track_id_fkey,
    ADD CONSTRAINT plays_track_id_fkey FOREIGN KEY (track_id) REFERENCES tracks (id);
DROP TABLE playlist_tracks, playlists, covers;
ALTER TABLE tracks DROP COLUMN artist, DROP COLUMN liked, DROP COLUMN added_at, DROP COLUMN last_played_at, DROP COLUMN modified_ms;
