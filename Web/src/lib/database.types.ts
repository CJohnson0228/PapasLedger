
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "public": {
          Tables: {
            "accounts": {
                  Row: {
                    "archived": boolean,"color": string,"created_at": string,"id": string,"kind": string,"legacy_id": string | null,"name": string,"opening_balance": number,"opening_date": string,"sort_order": number,"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "archived"?: boolean,"color"?: string,"created_at"?: string,"id"?: string,"kind"?: string,"legacy_id"?: string | null,"name": string,"opening_balance"?: number,"opening_date"?: string,"sort_order"?: number,"updated_at"?: string,"user_id"?: string
                  }
                  Update: {
                    "archived"?: boolean,"color"?: string,"created_at"?: string,"id"?: string,"kind"?: string,"legacy_id"?: string | null,"name"?: string,"opening_balance"?: number,"opening_date"?: string,"sort_order"?: number,"updated_at"?: string,"user_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"budgets": {
                  Row: {
                    "account_id": string | null,"amount": number,"category_id": string,"created_at": string,"id": string,"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "account_id"?: string | null,"amount": number,"category_id": string,"created_at"?: string,"id"?: string,"updated_at"?: string,"user_id"?: string
                  }
                  Update: {
                    "account_id"?: string | null,"amount"?: number,"category_id"?: string,"created_at"?: string,"id"?: string,"updated_at"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "budgets_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "account_summaries"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "budgets_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "accounts"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "budgets_category_id_user_id_fkey"
      columns: ["category_id","user_id"]
isOneToOne: false
      referencedRelation: "categories"
      referencedColumns: ["id","user_id"]
    }
                  ]
                },"categories": {
                  Row: {
                    "archived": boolean,"color": string,"created_at": string,"icon": string,"id": string,"kind": Database["public"]['Enums']["category_kind"],"legacy_name": string | null,"name": string,"sort_order": number,"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "archived"?: boolean,"color"?: string,"created_at"?: string,"icon"?: string,"id"?: string,"kind"?: Database["public"]['Enums']["category_kind"],"legacy_name"?: string | null,"name": string,"sort_order"?: number,"updated_at"?: string,"user_id"?: string
                  }
                  Update: {
                    "archived"?: boolean,"color"?: string,"created_at"?: string,"icon"?: string,"id"?: string,"kind"?: Database["public"]['Enums']["category_kind"],"legacy_name"?: string | null,"name"?: string,"sort_order"?: number,"updated_at"?: string,"user_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"legacy_imports": {
                  Row: {
                    "account_ids": (string)[],"file_name": string | null,"id": string,"imported_at": string,"payload": NonNullable<Json>,"summary": NonNullable<Json>,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "account_ids"?: (string)[],"file_name"?: string | null,"id"?: string,"imported_at"?: string,"payload": NonNullable<Json>,"summary": NonNullable<Json>,"user_id"?: string
                  }
                  Update: {
                    "account_ids"?: (string)[],"file_name"?: string | null,"id"?: string,"imported_at"?: string,"payload"?: NonNullable<Json>,"summary"?: NonNullable<Json>,"user_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"profiles": {
                  Row: {
                    "created_at": string,"display_name": string | null,"id": string,"timezone": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"display_name"?: string | null,"id": string,"timezone"?: string,"updated_at"?: string
                  }
                  Update: {
                    "created_at"?: string,"display_name"?: string | null,"id"?: string,"timezone"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    
                  ]
                },"reconciliation_notes": {
                  Row: {
                    "account_id": string,"bank_balance": number,"checkbook_balance": number,"created_at": string,"difference": number | null,"id": string,"memo": string | null,"noted_on": string,"outstanding_total": number,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "account_id": string,"bank_balance": number,"checkbook_balance": number,"created_at"?: string,"difference"?: never,"id"?: string,"memo"?: string | null,"noted_on"?: string,"outstanding_total": number,"user_id"?: string
                  }
                  Update: {
                    "account_id"?: string,"bank_balance"?: number,"checkbook_balance"?: number,"created_at"?: string,"difference"?: never,"id"?: string,"memo"?: string | null,"noted_on"?: string,"outstanding_total"?: number,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "reconciliation_notes_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "account_summaries"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "reconciliation_notes_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "accounts"
      referencedColumns: ["id","user_id"]
    }
                  ]
                },"transactions": {
                  Row: {
                    "account_id": string,"amount": number,"category_id": string | null,"check_num": string | null,"created_at": string,"id": string,"is_opening_balance": boolean,"legacy_id": string | null,"memo": string | null,"occurred_on": string,"payee": string,"reconciled": boolean,"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "account_id": string,"amount": number,"category_id"?: string | null,"check_num"?: string | null,"created_at"?: string,"id"?: string,"is_opening_balance"?: boolean,"legacy_id"?: string | null,"memo"?: string | null,"occurred_on": string,"payee"?: string,"reconciled"?: boolean,"updated_at"?: string,"user_id"?: string
                  }
                  Update: {
                    "account_id"?: string,"amount"?: number,"category_id"?: string | null,"check_num"?: string | null,"created_at"?: string,"id"?: string,"is_opening_balance"?: boolean,"legacy_id"?: string | null,"memo"?: string | null,"occurred_on"?: string,"payee"?: string,"reconciled"?: boolean,"updated_at"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "transactions_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "account_summaries"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "transactions_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "accounts"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "transactions_category_id_user_id_fkey"
      columns: ["category_id","user_id"]
isOneToOne: false
      referencedRelation: "categories"
      referencedColumns: ["id","user_id"]
    }
                  ]
                }
          }
          Views: {
            "account_summaries": {
                  Row: {
                    "archived": boolean,"color": string,"created_at": string,"current_balance": number | null,"id": string,"kind": string,"last_activity_on": string | null,"legacy_id": string | null,"name": string,"opening_balance": number,"opening_date": string,"outstanding_total": number | null,"reconciled_balance": number | null,"sort_order": number,"transaction_count": number | null,"unreconciled_count": number | null,"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                },"ledger_entries": {
                  Row: {
                    "account_id": string,"amount": number,"category_color": string | null,"category_icon": string | null,"category_id": string | null,"category_name": string | null,"check_num": string | null,"created_at": string,"id": string,"is_opening_balance": boolean,"memo": string | null,"occurred_on": string,"payee": string,"position": number | null,"reconciled": boolean,"running_balance": number | null,"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "transactions_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "account_summaries"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "transactions_account_id_user_id_fkey"
      columns: ["account_id","user_id"]
isOneToOne: false
      referencedRelation: "accounts"
      referencedColumns: ["id","user_id"]
    },{
      foreignKeyName: "transactions_category_id_user_id_fkey"
      columns: ["category_id","user_id"]
isOneToOne: false
      referencedRelation: "categories"
      referencedColumns: ["id","user_id"]
    }
                  ]
                }
          }
          Functions: {
            "_bucket_interval":
{ Args: { "p_bucket": string }; Returns: string
                           },
"_check_bucket":
{ Args: { "p_bucket": string }; Returns: undefined
                           },
"_legacy_date":
{ Args: { "p": Json,"p_tz": string }; Returns: string
                           },
"_try_numeric":
{ Args: { "p": Json }; Returns: number
                           },
"_try_uuid":
{ Args: { "p": string }; Returns: string
                           },
"import_legacy_backup":
{ Args: { "p_dry_run"?: boolean,"p_file_name"?: string,"p_payload": Json,"p_timezone"?: string }; Returns: Json
                           },
"ledger_months":
{ Args: { "p_account_id": string }; Returns: {
              "entry_count": number,"month": string
            }[]
                           },
"payee_suggestions":
{ Args: { "p_limit"?: number,"p_query"?: string }; Returns: {
              "amount": number,"category_id": string,"last_used": string,"payee": string,"uses": number
            }[]
                           },
"report_balance_history":
{ Args: { "p_account_ids"?: (string)[],"p_bucket"?: string,"p_from": string,"p_to": string }; Returns: {
              "account_id": string,"balance": number,"bucket": string
            }[]
                           },
"report_budget_status":
{ Args: { "p_account_id"?: string,"p_month": string }; Returns: {
              "budget_id": string,"budgeted": number,"category_id": string,"color": string,"icon": string,"name": string,"pct": number,"remaining": number,"spent": number
            }[]
                           },
"report_cashflow":
{ Args: { "p_account_ids"?: (string)[],"p_bucket"?: string,"p_from": string,"p_to": string }; Returns: {
              "bucket": string,"inflow": number,"net": number,"outflow": number
            }[]
                           },
"report_category_totals":
{ Args: { "p_account_ids"?: (string)[],"p_from": string,"p_to": string }; Returns: {
              "category_id": string,"color": string,"icon": string,"kind": Database["public"]['Enums']["category_kind"],"name": string,"received": number,"spent": number,"tx_count": number
            }[]
                           },
"seed_default_categories":
{ Args: { "p_user_id": string }; Returns: undefined
                           },
"undo_legacy_import":
{ Args: { "p_import_id": string }; Returns: number
                           }
          }
          Enums: {
            "category_kind": "expense"|"income"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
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
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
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
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "public": {
          Enums: {
            "category_kind": ["expense", "income"]
          }
        }
} as const
