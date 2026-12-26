// Generated read-only from the original Community Policing Supabase project.
// Project ref: ckrcqevyxbvfzeirdbbv
// Generated: 2026-12-26
// Do not use this file to point the QA app at production.

export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.1"
  }
  private: {
    Tables: {
      [_ in never]: never
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      auth_access_scope: { Args: Record<PropertyKey, never>; Returns: string }
      auth_command_id: { Args: Record<PropertyKey, never>; Returns: string }
      auth_department: { Args: Record<PropertyKey, never>; Returns: string }
      auth_division_id: { Args: Record<PropertyKey, never>; Returns: string }
      auth_org_level: { Args: Record<PropertyKey, never>; Returns: string }
      auth_read_only: { Args: Record<PropertyKey, never>; Returns: boolean }
      auth_role: { Args: Record<PropertyKey, never>; Returns: string }
      haversine_km: {
        Args: { lat1: number; lat2: number; lng1: number; lng2: number }
        Returns: number
      }
      in_org_scope: {
        Args: { row_command_id: string; row_division_id: string }
        Returns: boolean
      }
      is_admin: { Args: Record<PropertyKey, never>; Returns: boolean }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
  public: {
    Tables: {
      audit_log: {
        Row: {
          action: string
          actor_id: string | null
          actor_name: string
          actor_role: string | null
          created_at: string
          details: string | null
          entity: string | null
          entity_id: string | null
          id: string
          severity: string | null
        }
        ComputedFields: never
        Insert: {
          action: string
          actor_id?: string | null
          actor_name: string
          actor_role?: string | null
          created_at?: string
          details?: string | null
          entity?: string | null
          entity_id?: string | null
          id?: string
          severity?: string | null
        }
        Update: {
          action?: string
          actor_id?: string | null
          actor_name?: string
          actor_role?: string | null
          created_at?: string
          details?: string | null
          entity?: string | null
          entity_id?: string | null
          id?: string
          severity?: string | null
        }
        Relationships: []
      }
      body_cam_recording: {
        Row: {
          case_ref: string | null
          created_at: string
          custody_notes: string | null
          duration: string | null
          end_time: string | null
          id: string
          latitude: number | null
          location: string | null
          longitude: number | null
          officer_id: string | null
          officer_name: string
          recording_url: string | null
          shift_date: string
          start_time: string | null
          status: string | null
          uploaded_by: string | null
        }
        ComputedFields: never
        Insert: {
          case_ref?: string | null
          created_at?: string
          custody_notes?: string | null
          duration?: string | null
          end_time?: string | null
          id?: string
          latitude?: number | null
          location?: string | null
          longitude?: number | null
          officer_id?: string | null
          officer_name: string
          recording_url?: string | null
          shift_date: string
          start_time?: string | null
          status?: string | null
          uploaded_by?: string | null
        }
        Update: {
          case_ref?: string | null
          created_at?: string
          custody_notes?: string | null
          duration?: string | null
          end_time?: string | null
          id?: string
          latitude?: number | null
          location?: string | null
          longitude?: number | null
          officer_id?: string | null
          officer_name?: string
          recording_url?: string | null
          shift_date?: string
          start_time?: string | null
          status?: string | null
          uploaded_by?: string | null
        }
        Relationships: []
      }
      camera: {
        Row: {
          code: string
          created_at: string
          feed_url: string | null
          id: string
          installed_date: string | null
          latitude: number | null
          lga: string | null
          location: string | null
          longitude: number | null
          name: string
          status: string | null
          updated_at: string
          zone: string | null
        }
        ComputedFields: never
        Insert: {
          code: string
          created_at?: string
          feed_url?: string | null
          id?: string
          installed_date?: string | null
          latitude?: number | null
          lga?: string | null
          location?: string | null
          longitude?: number | null
          name: string
          status?: string | null
          updated_at?: string
          zone?: string | null
        }
        Update: {
          code?: string
          created_at?: string
          feed_url?: string | null
          id?: string
          installed_date?: string | null
          latitude?: number | null
          lga?: string | null
          location?: string | null
          longitude?: number | null
          name?: string
          status?: string | null
          updated_at?: string
          zone?: string | null
        }
        Relationships: []
      }
      case: {
        Row: {
          case_ref: string | null
          classification: string
          clearance_level: string | null
          close_date: string | null
          closure_report: string | null
          command_id: string | null
          court_date: string | null
          created_at: string
          created_by: string | null
          department: string
          division_id: string | null
          id: string
          judgment: string | null
          lead_officer_id: string | null
          lead_officer_name: string | null
          location_of_interest: string | null
          open_date: string
          persons_of_interest: string | null
          priority: string | null
          status: string | null
          summary: string
          title: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          case_ref?: string | null
          classification?: string
          clearance_level?: string | null
          close_date?: string | null
          closure_report?: string | null
          command_id?: string | null
          court_date?: string | null
          created_at?: string
          created_by?: string | null
          department?: string
          division_id?: string | null
          id?: string
          judgment?: string | null
          lead_officer_id?: string | null
          lead_officer_name?: string | null
          location_of_interest?: string | null
          open_date: string
          persons_of_interest?: string | null
          priority?: string | null
          status?: string | null
          summary: string
          title: string
          updated_at?: string
        }
        Update: {
          case_ref?: string | null
          classification?: string
          clearance_level?: string | null
          close_date?: string | null
          closure_report?: string | null
          command_id?: string | null
          court_date?: string | null
          created_at?: string
          created_by?: string | null
          department?: string
          division_id?: string | null
          id?: string
          judgment?: string | null
          lead_officer_id?: string | null
          lead_officer_name?: string | null
          location_of_interest?: string | null
          open_date?: string
          persons_of_interest?: string | null
          priority?: string | null
          status?: string | null
          summary?: string
          title?: string
          updated_at?: string
        }
        Relationships: []
      }
      case_note: {
        Row: {
          author_id: string | null
          author_name: string | null
          case_id: string
          case_ref: string | null
          created_at: string
          entry_type: string | null
          id: string
          note: string
        }
        ComputedFields: never
        Insert: {
          author_id?: string | null
          author_name?: string | null
          case_id: string
          case_ref?: string | null
          created_at?: string
          entry_type?: string | null
          id?: string
          note: string
        }
        Update: {
          author_id?: string | null
          author_name?: string | null
          case_id?: string
          case_ref?: string | null
          created_at?: string
          entry_type?: string | null
          id?: string
          note?: string
        }
        Relationships: []
      }
      citizen_account: {
        Row: {
          created_at: string
          created_date_custom: string | null
          display_name: string | null
          id: string
          last_active: string | null
          phone_number: string
          reports_submitted: number | null
          status: string | null
          total_points: number | null
          updated_at: string
          verified: boolean | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_date_custom?: string | null
          display_name?: string | null
          id?: string
          last_active?: string | null
          phone_number: string
          reports_submitted?: number | null
          status?: string | null
          total_points?: number | null
          updated_at?: string
          verified?: boolean | null
        }
        Update: {
          created_at?: string
          created_date_custom?: string | null
          display_name?: string | null
          id?: string
          last_active?: string | null
          phone_number?: string
          reports_submitted?: number | null
          status?: string | null
          total_points?: number | null
          updated_at?: string
          verified?: boolean | null
        }
        Relationships: []
      }
      command: {
        Row: {
          base44_id: string | null
          centroid_verified: boolean
          code: string | null
          corps_superintendent_id: string | null
          corps_superintendent_name: string | null
          created_at: string
          deputy_superintendent_id: string | null
          deputy_superintendent_name: string | null
          division_id: string | null
          division_name: string
          id: string
          latitude: number | null
          longitude: number | null
          name: string
          officer_count: number | null
          station_id: string | null
          status: string | null
          type: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          base44_id?: string | null
          centroid_verified?: boolean
          code?: string | null
          corps_superintendent_id?: string | null
          corps_superintendent_name?: string | null
          created_at?: string
          deputy_superintendent_id?: string | null
          deputy_superintendent_name?: string | null
          division_id?: string | null
          division_name: string
          id?: string
          latitude?: number | null
          longitude?: number | null
          name: string
          officer_count?: number | null
          station_id?: string | null
          status?: string | null
          type?: string | null
          updated_at?: string
        }
        Update: {
          base44_id?: string | null
          centroid_verified?: boolean
          code?: string | null
          corps_superintendent_id?: string | null
          corps_superintendent_name?: string | null
          created_at?: string
          deputy_superintendent_id?: string | null
          deputy_superintendent_name?: string | null
          division_id?: string | null
          division_name?: string
          id?: string
          latitude?: number | null
          longitude?: number | null
          name?: string
          officer_count?: number | null
          station_id?: string | null
          status?: string | null
          type?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      division: {
        Row: {
          assistant_commander_id: string | null
          assistant_commander_name: string | null
          base44_id: string | null
          code: string
          created_at: string
          deputy_commander_id: string | null
          deputy_commander_name: string | null
          divisional_commander_id: string | null
          divisional_commander_name: string | null
          headquarters_address: string | null
          headquarters_station_id: string | null
          id: string
          lgas_covered: string | null
          name: string
          officer_count: number | null
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assistant_commander_id?: string | null
          assistant_commander_name?: string | null
          base44_id?: string | null
          code: string
          created_at?: string
          deputy_commander_id?: string | null
          deputy_commander_name?: string | null
          divisional_commander_id?: string | null
          divisional_commander_name?: string | null
          headquarters_address?: string | null
          headquarters_station_id?: string | null
          id?: string
          lgas_covered?: string | null
          name: string
          officer_count?: number | null
          status?: string
          updated_at?: string
        }
        Update: {
          assistant_commander_id?: string | null
          assistant_commander_name?: string | null
          base44_id?: string | null
          code?: string
          created_at?: string
          deputy_commander_id?: string | null
          deputy_commander_name?: string | null
          divisional_commander_id?: string | null
          divisional_commander_name?: string | null
          headquarters_address?: string | null
          headquarters_station_id?: string | null
          id?: string
          lgas_covered?: string | null
          name?: string
          officer_count?: number | null
          status?: string
          updated_at?: string
        }
        Relationships: []
      }
      drone: {
        Row: {
          assigned_pilot: string | null
          battery_level: number | null
          created_at: string
          id: string
          last_flight: string | null
          location: string | null
          model: string | null
          name: string
          serial: string
          status: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assigned_pilot?: string | null
          battery_level?: number | null
          created_at?: string
          id?: string
          last_flight?: string | null
          location?: string | null
          model?: string | null
          name: string
          serial: string
          status?: string | null
          updated_at?: string
        }
        Update: {
          assigned_pilot?: string | null
          battery_level?: number | null
          created_at?: string
          id?: string
          last_flight?: string | null
          location?: string | null
          model?: string | null
          name?: string
          serial?: string
          status?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      drone_mission: {
        Row: {
          area: string | null
          created_at: string
          drone_id: string
          drone_name: string | null
          end_time: string | null
          footage_url: string | null
          geo_fence: string | null
          id: string
          mission_ref: string
          notes: string | null
          pilot: string | null
          purpose: string | null
          start_time: string | null
          status: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          area?: string | null
          created_at?: string
          drone_id: string
          drone_name?: string | null
          end_time?: string | null
          footage_url?: string | null
          geo_fence?: string | null
          id?: string
          mission_ref: string
          notes?: string | null
          pilot?: string | null
          purpose?: string | null
          start_time?: string | null
          status?: string | null
          updated_at?: string
        }
        Update: {
          area?: string | null
          created_at?: string
          drone_id?: string
          drone_name?: string | null
          end_time?: string | null
          footage_url?: string | null
          geo_fence?: string | null
          id?: string
          mission_ref?: string
          notes?: string | null
          pilot?: string | null
          purpose?: string | null
          start_time?: string | null
          status?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      evidence: {
        Row: {
          case_id: string
          case_ref: string | null
          collected_by: string | null
          collected_date: string | null
          created_at: string
          custody_notes: string | null
          description: string | null
          disposition: string | null
          disposition_date: string | null
          disposition_notes: string | null
          file_url: string | null
          id: string
          title: string
          type: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          case_id: string
          case_ref?: string | null
          collected_by?: string | null
          collected_date?: string | null
          created_at?: string
          custody_notes?: string | null
          description?: string | null
          disposition?: string | null
          disposition_date?: string | null
          disposition_notes?: string | null
          file_url?: string | null
          id?: string
          title: string
          type?: string | null
          updated_at?: string
        }
        Update: {
          case_id?: string
          case_ref?: string | null
          collected_by?: string | null
          collected_date?: string | null
          created_at?: string
          custody_notes?: string | null
          description?: string | null
          disposition?: string | null
          disposition_date?: string | null
          disposition_notes?: string | null
          file_url?: string | null
          id?: string
          title?: string
          type?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      incident: {
        Row: {
          address_command_id: string | null
          anonymous: boolean | null
          assigned_officer_id: string | null
          assigned_officer_name: string | null
          case_ref: string | null
          citizen_account_id: string | null
          citizen_contact: string | null
          command_id: string | null
          created_at: string
          created_by: string | null
          department: string
          description: string
          division_id: string | null
          fatalities: number | null
          gps_accuracy_m: number | null
          gps_captured: boolean
          id: string
          incident_date: string
          injuries: number | null
          latitude: number | null
          lga: string | null
          location: string
          longitude: number | null
          media_url: string | null
          points_awarded: number | null
          points_status: string | null
          priority: string
          reporter_name: string | null
          reporter_officer_id: string | null
          reporter_phone: string | null
          routed_distance_km: number | null
          routing_confirmed: boolean | null
          routing_method: string | null
          routing_note: string | null
          source: string | null
          state: string | null
          status: string | null
          suspect_info: string | null
          title: string
          type: string
          updated_at: string
          victims: string | null
          weapon_involved: boolean | null
        }
        ComputedFields: never
        Insert: {
          address_command_id?: string | null
          anonymous?: boolean | null
          assigned_officer_id?: string | null
          assigned_officer_name?: string | null
          case_ref?: string | null
          citizen_account_id?: string | null
          citizen_contact?: string | null
          command_id?: string | null
          created_at?: string
          created_by?: string | null
          department?: string
          description: string
          division_id?: string | null
          fatalities?: number | null
          gps_accuracy_m?: number | null
          gps_captured?: boolean
          id?: string
          incident_date: string
          injuries?: number | null
          latitude?: number | null
          lga?: string | null
          location: string
          longitude?: number | null
          media_url?: string | null
          points_awarded?: number | null
          points_status?: string | null
          priority?: string
          reporter_name?: string | null
          reporter_officer_id?: string | null
          reporter_phone?: string | null
          routed_distance_km?: number | null
          routing_confirmed?: boolean | null
          routing_method?: string | null
          routing_note?: string | null
          source?: string | null
          state?: string | null
          status?: string | null
          suspect_info?: string | null
          title: string
          type?: string
          updated_at?: string
          victims?: string | null
          weapon_involved?: boolean | null
        }
        Update: {
          address_command_id?: string | null
          anonymous?: boolean | null
          assigned_officer_id?: string | null
          assigned_officer_name?: string | null
          case_ref?: string | null
          citizen_account_id?: string | null
          citizen_contact?: string | null
          command_id?: string | null
          created_at?: string
          created_by?: string | null
          department?: string
          description?: string
          division_id?: string | null
          fatalities?: number | null
          gps_accuracy_m?: number | null
          gps_captured?: boolean
          id?: string
          incident_date?: string
          injuries?: number | null
          latitude?: number | null
          lga?: string | null
          location?: string
          longitude?: number | null
          media_url?: string | null
          points_awarded?: number | null
          points_status?: string | null
          priority?: string
          reporter_name?: string | null
          reporter_officer_id?: string | null
          reporter_phone?: string | null
          routed_distance_km?: number | null
          routing_confirmed?: boolean | null
          routing_method?: string | null
          routing_note?: string | null
          source?: string | null
          state?: string | null
          status?: string | null
          suspect_info?: string | null
          title?: string
          type?: string
          updated_at?: string
          victims?: string | null
          weapon_involved?: boolean | null
        }
        Relationships: []
      }
      informant: {
        Row: {
          alias: string | null
          associated_cases: string | null
          contact_info: string | null
          created_at: string
          handler_officer_id: string | null
          handler_officer_name: string
          id: string
          informant_code: string
          last_contact_date: string | null
          notes: string | null
          payment_notes: string | null
          real_name: string | null
          recruitment_date: string | null
          reliability_rating: string | null
          risk_level: string | null
          status: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          alias?: string | null
          associated_cases?: string | null
          contact_info?: string | null
          created_at?: string
          handler_officer_id?: string | null
          handler_officer_name: string
          id?: string
          informant_code: string
          last_contact_date?: string | null
          notes?: string | null
          payment_notes?: string | null
          real_name?: string | null
          recruitment_date?: string | null
          reliability_rating?: string | null
          risk_level?: string | null
          status?: string | null
          updated_at?: string
        }
        Update: {
          alias?: string | null
          associated_cases?: string | null
          contact_info?: string | null
          created_at?: string
          handler_officer_id?: string | null
          handler_officer_name?: string
          id?: string
          informant_code?: string
          last_contact_date?: string | null
          notes?: string | null
          payment_notes?: string | null
          real_name?: string | null
          recruitment_date?: string | null
          reliability_rating?: string | null
          risk_level?: string | null
          status?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      link: {
        Row: {
          confidence: string | null
          created_at: string
          created_by: string | null
          date_created: string | null
          id: string
          link_ref: string | null
          notes: string | null
          relationship_type: string
          source_id: string | null
          source_label: string
          source_type: string
          target_id: string | null
          target_label: string
          target_type: string
        }
        ComputedFields: never
        Insert: {
          confidence?: string | null
          created_at?: string
          created_by?: string | null
          date_created?: string | null
          id?: string
          link_ref?: string | null
          notes?: string | null
          relationship_type: string
          source_id?: string | null
          source_label: string
          source_type: string
          target_id?: string | null
          target_label: string
          target_type: string
        }
        Update: {
          confidence?: string | null
          created_at?: string
          created_by?: string | null
          date_created?: string | null
          id?: string
          link_ref?: string | null
          notes?: string | null
          relationship_type?: string
          source_id?: string | null
          source_label?: string
          source_type?: string
          target_id?: string | null
          target_label?: string
          target_type?: string
        }
        Relationships: []
      }
      notification: {
        Row: {
          channel: string | null
          created_at: string
          delivery_error: string | null
          delivery_status: string | null
          id: string
          is_emergency_broadcast: boolean | null
          link: string | null
          message: string
          read: boolean | null
          recipient_email: string | null
          recipient_phone: string | null
          sent_at: string | null
          title: string
          type: string | null
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          channel?: string | null
          created_at?: string
          delivery_error?: string | null
          delivery_status?: string | null
          id?: string
          is_emergency_broadcast?: boolean | null
          link?: string | null
          message: string
          read?: boolean | null
          recipient_email?: string | null
          recipient_phone?: string | null
          sent_at?: string | null
          title: string
          type?: string | null
          user_id?: string | null
        }
        Update: {
          channel?: string | null
          created_at?: string
          delivery_error?: string | null
          delivery_status?: string | null
          id?: string
          is_emergency_broadcast?: boolean | null
          link?: string | null
          message?: string
          read?: boolean | null
          recipient_email?: string | null
          recipient_phone?: string | null
          sent_at?: string | null
          title?: string
          type?: string | null
          user_id?: string | null
        }
        Relationships: []
      }
      occurrence_book: {
        Row: {
          created_at: string
          created_by: string | null
          entry_hash: string
          entry_number: number
          entry_type: string
          id: string
          narrative: string
          occurred_at: string
          officer_id: string | null
          officer_name: string
          prev_hash: string | null
          related_case_id: string | null
          related_incident_id: string | null
          station_id: string | null
          station_name: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by?: string | null
          entry_hash: string
          entry_number?: number
          entry_type?: string
          id?: string
          narrative: string
          occurred_at?: string
          officer_id?: string | null
          officer_name: string
          prev_hash?: string | null
          related_case_id?: string | null
          related_incident_id?: string | null
          station_id?: string | null
          station_name?: string | null
        }
        Update: {
          created_at?: string
          created_by?: string | null
          entry_hash?: string
          entry_number?: number
          entry_type?: string
          id?: string
          narrative?: string
          occurred_at?: string
          officer_id?: string | null
          officer_name?: string
          prev_hash?: string | null
          related_case_id?: string | null
          related_incident_id?: string | null
          station_id?: string | null
          station_name?: string | null
        }
        Relationships: []
      }
      officer: {
        Row: {
          active_cases: number | null
          base44_id: string | null
          command_id: string | null
          command_name: string | null
          created_at: string
          department: string
          division_id: string | null
          division_name: string | null
          email: string | null
          full_name: string | null
          functional_head_id: string | null
          functional_head_name: string | null
          gender: string | null
          geographic_supervisor_id: string | null
          geographic_supervisor_name: string | null
          id: string
          join_date: string | null
          lga: string | null
          lnsc_number: string | null
          lnsc_role: string | null
          org_level: string | null
          password_last_changed: string | null
          password_set: boolean | null
          phone: string | null
          rank: string
          service_no: string | null
          station: string | null
          station_id: string | null
          status: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          active_cases?: number | null
          base44_id?: string | null
          command_id?: string | null
          command_name?: string | null
          created_at?: string
          department?: string
          division_id?: string | null
          division_name?: string | null
          email?: string | null
          full_name?: string | null
          functional_head_id?: string | null
          functional_head_name?: string | null
          gender?: string | null
          geographic_supervisor_id?: string | null
          geographic_supervisor_name?: string | null
          id?: string
          join_date?: string | null
          lga?: string | null
          lnsc_number?: string | null
          lnsc_role?: string | null
          org_level?: string | null
          password_last_changed?: string | null
          password_set?: boolean | null
          phone?: string | null
          rank: string
          service_no?: string | null
          station?: string | null
          station_id?: string | null
          status?: string | null
          updated_at?: string
        }
        Update: {
          active_cases?: number | null
          base44_id?: string | null
          command_id?: string | null
          command_name?: string | null
          created_at?: string
          department?: string
          division_id?: string | null
          division_name?: string | null
          email?: string | null
          full_name?: string | null
          functional_head_id?: string | null
          functional_head_name?: string | null
          gender?: string | null
          geographic_supervisor_id?: string | null
          geographic_supervisor_name?: string | null
          id?: string
          join_date?: string | null
          lga?: string | null
          lnsc_number?: string | null
          lnsc_role?: string | null
          org_level?: string | null
          password_last_changed?: string | null
          password_set?: boolean | null
          phone?: string | null
          rank?: string
          service_no?: string | null
          station?: string | null
          station_id?: string | null
          status?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      officer_credential: {
        Row: {
          created_at: string
          id: string
          lnsc_number: string
          officer_id: string
          password_hash: string
          session_expires: string | null
          session_token: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          lnsc_number: string
          officer_id: string
          password_hash: string
          session_expires?: string | null
          session_token?: string | null
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          lnsc_number?: string
          officer_id?: string
          password_hash?: string
          session_expires?: string | null
          session_token?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      patrol_assignment: {
        Row: {
          assignment_ref: string | null
          completed_at: string | null
          created_at: string
          crew: string | null
          dispatch_location: string | null
          dispatched_at: string | null
          id: string
          incident_id: string
          incident_title: string | null
          lead_officer_id: string | null
          lead_officer_name: string
          notes: string | null
          priority: string | null
          status: string | null
          vehicle_id: string | null
          vehicle_registration: string | null
        }
        ComputedFields: never
        Insert: {
          assignment_ref?: string | null
          completed_at?: string | null
          created_at?: string
          crew?: string | null
          dispatch_location?: string | null
          dispatched_at?: string | null
          id?: string
          incident_id: string
          incident_title?: string | null
          lead_officer_id?: string | null
          lead_officer_name: string
          notes?: string | null
          priority?: string | null
          status?: string | null
          vehicle_id?: string | null
          vehicle_registration?: string | null
        }
        Update: {
          assignment_ref?: string | null
          completed_at?: string | null
          created_at?: string
          crew?: string | null
          dispatch_location?: string | null
          dispatched_at?: string | null
          id?: string
          incident_id?: string
          incident_title?: string | null
          lead_officer_id?: string | null
          lead_officer_name?: string
          notes?: string | null
          priority?: string | null
          status?: string | null
          vehicle_id?: string | null
          vehicle_registration?: string | null
        }
        Relationships: []
      }
      plate_scan: {
        Row: {
          alert_reason: string | null
          camera_id: string | null
          camera_name: string | null
          created_at: string
          id: string
          photo_url: string | null
          plate_number: string
          scan_location: string | null
          scanned_at: string | null
          scanned_by: string | null
          status: string | null
          vehicle_id: string | null
          vehicle_registration: string | null
        }
        ComputedFields: never
        Insert: {
          alert_reason?: string | null
          camera_id?: string | null
          camera_name?: string | null
          created_at?: string
          id?: string
          photo_url?: string | null
          plate_number: string
          scan_location?: string | null
          scanned_at?: string | null
          scanned_by?: string | null
          status?: string | null
          vehicle_id?: string | null
          vehicle_registration?: string | null
        }
        Update: {
          alert_reason?: string | null
          camera_id?: string | null
          camera_name?: string | null
          created_at?: string
          id?: string
          photo_url?: string | null
          plate_number?: string
          scan_location?: string | null
          scanned_at?: string | null
          scanned_by?: string | null
          status?: string | null
          vehicle_id?: string | null
          vehicle_registration?: string | null
        }
        Relationships: []
      }
      profiles: {
        Row: {
          access_scope: string | null
          command_id: string | null
          command_name: string | null
          created_at: string
          department: string | null
          division_id: string | null
          division_name: string | null
          email: string | null
          full_name: string | null
          id: string
          org_level: string | null
          police_role: string | null
          read_only: boolean
          role: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          access_scope?: string | null
          command_id?: string | null
          command_name?: string | null
          created_at?: string
          department?: string | null
          division_id?: string | null
          division_name?: string | null
          email?: string | null
          full_name?: string | null
          id: string
          org_level?: string | null
          police_role?: string | null
          read_only?: boolean
          role?: string
          updated_at?: string
        }
        Update: {
          access_scope?: string | null
          command_id?: string | null
          command_name?: string | null
          created_at?: string
          department?: string | null
          division_id?: string | null
          division_name?: string | null
          email?: string | null
          full_name?: string | null
          id?: string
          org_level?: string | null
          police_role?: string | null
          read_only?: boolean
          role?: string
          updated_at?: string
        }
        Relationships: []
      }
      push_config: {
        Row: {
          created_at: string
          enabled: boolean
          id: number
          vapid_private_key: string | null
          vapid_public_key: string | null
          vapid_subject: string
          webhook_secret: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          enabled?: boolean
          id?: number
          vapid_private_key?: string | null
          vapid_public_key?: string | null
          vapid_subject?: string
          webhook_secret?: string
        }
        Update: {
          created_at?: string
          enabled?: boolean
          id?: number
          vapid_private_key?: string | null
          vapid_public_key?: string | null
          vapid_subject?: string
          webhook_secret?: string
        }
        Relationships: []
      }
      push_delivery_log: {
        Row: {
          created_at: string
          error: string | null
          http_status: number | null
          id: string
          notification_id: string
          payload: Json | null
          status: string
          subscription_id: string | null
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          error?: string | null
          http_status?: number | null
          id?: string
          notification_id: string
          payload?: Json | null
          status?: string
          subscription_id?: string | null
          user_id?: string | null
        }
        Update: {
          created_at?: string
          error?: string | null
          http_status?: number | null
          id?: string
          notification_id?: string
          payload?: Json | null
          status?: string
          subscription_id?: string | null
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "push_delivery_log_subscription_id_fkey"
            columns: ["subscription_id"]
            isOneToOne: false
            referencedRelation: "push_subscription"
            referencedColumns: ["id"]
          },
        ]
      }
      push_subscription: {
        Row: {
          auth: string
          created_at: string
          endpoint: string
          failure_count: number
          id: string
          last_error: string | null
          last_success_at: string | null
          p256dh: string
          platform: string | null
          updated_at: string
          user_agent: string | null
          user_id: string
        }
        ComputedFields: never
        Insert: {
          auth: string
          created_at?: string
          endpoint: string
          failure_count?: number
          id?: string
          last_error?: string | null
          last_success_at?: string | null
          p256dh: string
          platform?: string | null
          updated_at?: string
          user_agent?: string | null
          user_id: string
        }
        Update: {
          auth?: string
          created_at?: string
          endpoint?: string
          failure_count?: number
          id?: string
          last_error?: string | null
          last_success_at?: string | null
          p256dh?: string
          platform?: string | null
          updated_at?: string
          user_agent?: string | null
          user_id?: string
        }
        Relationships: []
      }
      reward_points: {
        Row: {
          awarded_by: string | null
          created_at: string
          date_awarded: string | null
          id: string
          participant_name: string | null
          participant_ref: string
          participant_type: string
          points: number
          reason: string
          related_incident_id: string | null
          status: string | null
        }
        ComputedFields: never
        Insert: {
          awarded_by?: string | null
          created_at?: string
          date_awarded?: string | null
          id?: string
          participant_name?: string | null
          participant_ref: string
          participant_type: string
          points: number
          reason: string
          related_incident_id?: string | null
          status?: string | null
        }
        Update: {
          awarded_by?: string | null
          created_at?: string
          date_awarded?: string | null
          id?: string
          participant_name?: string | null
          participant_ref?: string
          participant_type?: string
          points?: number
          reason?: string
          related_incident_id?: string | null
          status?: string | null
        }
        Relationships: []
      }
      station: {
        Row: {
          address: string | null
          code: string
          command_id: string | null
          created_at: string
          division_id: string | null
          division_name: string | null
          id: string
          lga: string | null
          name: string
          oc_name: string | null
          oc_phone: string | null
          officer_count: number | null
          state: string | null
          status: string | null
          type: string
          updated_at: string
          vehicle_count: number | null
        }
        ComputedFields: never
        Insert: {
          address?: string | null
          code: string
          command_id?: string | null
          created_at?: string
          division_id?: string | null
          division_name?: string | null
          id?: string
          lga?: string | null
          name: string
          oc_name?: string | null
          oc_phone?: string | null
          officer_count?: number | null
          state?: string | null
          status?: string | null
          type?: string
          updated_at?: string
          vehicle_count?: number | null
        }
        Update: {
          address?: string | null
          code?: string
          command_id?: string | null
          created_at?: string
          division_id?: string | null
          division_name?: string | null
          id?: string
          lga?: string | null
          name?: string
          oc_name?: string | null
          oc_phone?: string | null
          officer_count?: number | null
          state?: string | null
          status?: string | null
          type?: string
          updated_at?: string
          vehicle_count?: number | null
        }
        Relationships: []
      }
      surveillance_record: {
        Row: {
          case_ref: string | null
          clearance_level: string | null
          conducted_by: string | null
          created_at: string
          date_conducted: string
          findings: string | null
          id: string
          location: string | null
          record_ref: string | null
          status: string | null
          subject: string | null
          surveillance_type: string
          title: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          case_ref?: string | null
          clearance_level?: string | null
          conducted_by?: string | null
          created_at?: string
          date_conducted: string
          findings?: string | null
          id?: string
          location?: string | null
          record_ref?: string | null
          status?: string | null
          subject?: string | null
          surveillance_type?: string
          title: string
          updated_at?: string
        }
        Update: {
          case_ref?: string | null
          clearance_level?: string | null
          conducted_by?: string | null
          created_at?: string
          date_conducted?: string
          findings?: string | null
          id?: string
          location?: string | null
          record_ref?: string | null
          status?: string | null
          subject?: string | null
          surveillance_type?: string
          title?: string
          updated_at?: string
        }
        Relationships: []
      }
      suspect: {
        Row: {
          age_estimate: string | null
          aliases: string | null
          created_at: string
          full_name: string
          gender: string | null
          id: string
          known_offenses: string | null
          last_known_location: string | null
          linked_cases: string | null
          notes: string | null
          photo_url: string | null
          physical_description: string | null
          status: string | null
          suspect_ref: string | null
          threat_level: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          age_estimate?: string | null
          aliases?: string | null
          created_at?: string
          full_name: string
          gender?: string | null
          id?: string
          known_offenses?: string | null
          last_known_location?: string | null
          linked_cases?: string | null
          notes?: string | null
          photo_url?: string | null
          physical_description?: string | null
          status?: string | null
          suspect_ref?: string | null
          threat_level?: string
          updated_at?: string
        }
        Update: {
          age_estimate?: string | null
          aliases?: string | null
          created_at?: string
          full_name?: string
          gender?: string | null
          id?: string
          known_offenses?: string | null
          last_known_location?: string | null
          linked_cases?: string | null
          notes?: string | null
          photo_url?: string | null
          physical_description?: string | null
          status?: string | null
          suspect_ref?: string | null
          threat_level?: string
          updated_at?: string
        }
        Relationships: []
      }
      vehicle: {
        Row: {
          assigned_station: string | null
          capacity: number | null
          created_at: string
          driver_officer_name: string | null
          flag_reason: string | null
          flagged: boolean | null
          id: string
          last_service_date: string | null
          registration: string
          status: string | null
          type: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assigned_station?: string | null
          capacity?: number | null
          created_at?: string
          driver_officer_name?: string | null
          flag_reason?: string | null
          flagged?: boolean | null
          id?: string
          last_service_date?: string | null
          registration: string
          status?: string | null
          type?: string
          updated_at?: string
        }
        Update: {
          assigned_station?: string | null
          capacity?: number | null
          created_at?: string
          driver_officer_name?: string | null
          flag_reason?: string | null
          flagged?: boolean | null
          id?: string
          last_service_date?: string | null
          registration?: string
          status?: string | null
          type?: string
          updated_at?: string
        }
        Relationships: []
      }
      watchlist: {
        Row: {
          added_by: string | null
          alert_on_detection: boolean | null
          created_at: string
          date_added: string | null
          id: string
          label: string
          linked_case_ref: string | null
          notes: string | null
          reason: string
          reference_id: string | null
          status: string | null
          threat_level: string | null
          watchlist_type: string
        }
        ComputedFields: never
        Insert: {
          added_by?: string | null
          alert_on_detection?: boolean | null
          created_at?: string
          date_added?: string | null
          id?: string
          label: string
          linked_case_ref?: string | null
          notes?: string | null
          reason: string
          reference_id?: string | null
          status?: string | null
          threat_level?: string | null
          watchlist_type: string
        }
        Update: {
          added_by?: string | null
          alert_on_detection?: boolean | null
          created_at?: string
          date_added?: string | null
          id?: string
          label?: string
          linked_case_ref?: string | null
          notes?: string | null
          reason?: string
          reference_id?: string | null
          status?: string | null
          threat_level?: string | null
          watchlist_type?: string
        }
        Relationships: []
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      get_citizen_summary: {
        Args: { p_phone: string }
        Returns: {
          display_name: string
          reports_submitted: number
          status: string
          total_points: number
          verified: boolean
        }[]
      }
      get_push_public_key: { Args: Record<PropertyKey, never>; Returns: string }
      remove_push_subscription: {
        Args: { p_endpoint: string }
        Returns: boolean
      }
      send_test_push: { Args: Record<PropertyKey, never>; Returns: number }
      submit_citizen_report: {
        Args: {
          p_anonymous: boolean
          p_description: string
          p_display_name: string
          p_gps_accuracy?: number
          p_latitude?: number
          p_lga: string
          p_location: string
          p_longitude?: number
          p_media_url: string
          p_phone: string
          p_type: string
        }
        Returns: string
      }
      upsert_push_subscription: {
        Args: {
          p_auth: string
          p_endpoint: string
          p_p256dh: string
          p_platform?: string
          p_user_agent?: string
        }
        Returns: string
      }
      verify_occurrence_book_chain: {
        Args: Record<PropertyKey, never>
        Returns: {
          first_broken_entry: number
          is_valid: boolean
        }[]
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  private: {
    Enums: {},
  },
  public: {
    Enums: {},
  },
} as const
