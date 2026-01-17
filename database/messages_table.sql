-- Table pour stocker les messages entre clients et prestataires
-- Cette table doit être créée dans Supabase

CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  receiver_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'TEXT', -- TEXT, VOICE_CALL, VIDEO_CALL, SYSTEM
  call_duration INTEGER, -- Durée en secondes pour les appels
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  -- Index pour améliorer les performances
  CONSTRAINT messages_type_check CHECK (type IN ('TEXT', 'VOICE_CALL', 'VIDEO_CALL', 'SYSTEM'))
);

-- Index pour améliorer les requêtes
CREATE INDEX IF NOT EXISTS idx_messages_booking_id ON messages(booking_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_receiver_id ON messages(receiver_id);
CREATE INDEX IF NOT EXISTS idx_messages_created_at ON messages(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_is_read ON messages(is_read) WHERE is_read = FALSE;

-- Politique RLS (Row Level Security) - Les utilisateurs ne peuvent voir que leurs propres messages
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Politique : Les utilisateurs peuvent voir les messages où ils sont expéditeur ou destinataire
CREATE POLICY "Users can view their own messages"
  ON messages FOR SELECT
  USING (
    auth.uid() = sender_id OR auth.uid() = receiver_id
  );

-- Politique : Les utilisateurs peuvent insérer des messages où ils sont expéditeur
CREATE POLICY "Users can send messages"
  ON messages FOR INSERT
  WITH CHECK (auth.uid() = sender_id);

-- Politique : Les utilisateurs peuvent mettre à jour leurs messages reçus (pour marquer comme lu)
CREATE POLICY "Users can update received messages"
  ON messages FOR UPDATE
  USING (auth.uid() = receiver_id)
  WITH CHECK (auth.uid() = receiver_id);

-- Commentaires
COMMENT ON TABLE messages IS 'Table pour stocker les messages entre clients et prestataires';
COMMENT ON COLUMN messages.type IS 'Type de message: TEXT, VOICE_CALL, VIDEO_CALL, SYSTEM';
COMMENT ON COLUMN messages.call_duration IS 'Durée de l''appel en secondes (uniquement pour les appels)';

