-- Identificação que o celular dá a cada ouvida, para um reenvio não contar de novo. Fica guardada com o
-- histórico, sem prazo, e sai junto com a faixa.
ALTER TABLE plays ADD COLUMN client_id uuid;
CREATE UNIQUE INDEX plays_client_id ON plays (client_id) WHERE client_id IS NOT NULL;
