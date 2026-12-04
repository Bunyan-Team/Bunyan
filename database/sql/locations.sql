CREATE TABLE public.locations (
    location_id SERIAL PRIMARY KEY,
    country varchar(100) NOT NULL,
    city varchar(100) NOT NULL,
    area varchar(150),
    latitude numeric(9,6) CONSTRAINT locations_latitude_check CHECK (latitude BETWEEN -90 AND 90),
    longitude numeric(9,6) CONSTRAINT locations_longitude_check CHECK (longitude BETWEEN -180 AND 180)
);
