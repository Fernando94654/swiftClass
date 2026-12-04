//
//  AddBookSheet.swift
//  chck2-23nov
//
//  Created by Alumno on 23/11/26.
//

import SwiftUI

struct AddBookSheet: View {
    @Environment(\.dismiss) private var dismiss
    let book : Book
    let bookVM : BookViewModel
    
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var showError: Bool = false
    
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("Full Name", text: $name)
                TextField("Email", text: $email)
            }
            .navigationTitle("Registro")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Save") {
                        save()
                        dismiss()
                    }
                    .disabled(!Book.isValid(name) || !Book.isValid(email))
                    
                }
            }.alert("Registro exitoso", isPresented: $showError) {
                Text("Gracias")
            }
        }
    }
    
    private func save() {
        do {
            try bookVM.update(book)
            showError = true
        } catch {
            return
        }
    }
}
