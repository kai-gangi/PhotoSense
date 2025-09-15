//
//  PhotoMetadata+CoreDataProperties.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/14/25.
//
//

import Foundation
import CoreData


extension PhotoMetadata {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<PhotoMetadata> {
        return NSFetchRequest<PhotoMetadata>(entityName: "PhotoMetadata")
    }

    @NSManaged public var id: String?
    @NSManaged public var tags: NSObject?
    @NSManaged public var date: String?
    @NSManaged public var location: String?
    @NSManaged public var fileType: String?
    @NSManaged public var title: String?
    @NSManaged public var text: String?

}

extension PhotoMetadata : Identifiable {

}
